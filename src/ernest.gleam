//// Convert Gleam diagnostics to colourful HTML, ansi code, or any other
//// format you want.
////
//// ```gleam
//// pub fn diagnostic_to_html(content: String) -> String {
////   case ernest.parse(content) {
////     // The diagnostic parsed successfully, convert it to colourful HTML
////     Ok(diagnostic) ->
////       "<pre><code>" <> ernest.to_html(diagnostic) <> "</pre></code>"
//// 
////     // This doesn't seem to be a diagnostic, pass it through as-is.
////     Error(Nil) -> "<pre><code>" <> content <> "</pre></code>"
////   }
//// }
//// ```

import gleam/int
import gleam/list
import gleam/result
import gleam/string
import gleam_community/ansi
import houdini
import splitter.{type Splitter}

pub type Diagnostic {
  Diagnostic(
    level: Level,
    title: String,
    path: String,
    line: Int,
    column: Int,
    gutter_size: Int,
    code: List(CodeLine),
    text: String,
  )
}

pub type CodeLine {
  CodeLine(gutter: String, before: String, highlight: String, after: String)
}

pub type Token {
  Plain(String)
  PlainBold(String)
  Cyan(String)
  Red(String)
  Yellow(String)
  RedBold(String)
  YellowBold(String)
}

pub type Level {
  ErrorLevel
  WarningLevel
}

/// Convert a Gleam diagnostic code to a list of tokens, which you can then
/// convert into whatever format you want.
///
/// If you wish to print to the terminal using ansi colours see `to_ansi`.
///
pub fn to_tokens(diagnostic: Diagnostic) -> List(Token) {
  let Diagnostic(
    level:,
    title:,
    path:,
    line:,
    column:,
    gutter_size:,
    code:,
    text:,
  ) = diagnostic

  let #(level, hl) = case level {
    ErrorLevel -> #(RedBold("error"), Red)
    WarningLevel -> #(YellowBold("warning"), Yellow)
  }
  let gutter = Plain(string.repeat(" ", gutter_size))

  let acc = [Plain("\n" <> text)]

  let acc =
    list.fold_right(code, acc, fn(acc, line) {
      let gutter = Cyan(line.gutter <> "│")
      case line {
        CodeLine(before:, highlight:, after:, ..) -> {
          [gutter, Plain(before), hl(highlight), Plain(after <> "\n"), ..acc]
        }
      }
    })

  let acc = [gutter, Cyan("│"), Plain("\n"), ..acc]

  let line = int.to_string(line)
  let column = int.to_string(column)
  let position = " " <> path <> ":" <> line <> ":" <> column <> "\n"
  let acc = [gutter, Cyan("┌─"), Plain(position), ..acc]

  let acc = [level, PlainBold(": " <> title <> "\n"), ..acc]

  acc
}

/// Highlight a Gleam diagnostic using terminal ansi colours!
///
/// If you wish to use some other colours or other format entirely see
/// `to_tokens`.
///
pub fn to_ansi(diagnostic: Diagnostic) -> String {
  diagnostic
  |> to_tokens
  |> list.fold("", fn(acc, token) {
    case token {
      Plain(string) -> acc <> string
      PlainBold(string) -> acc <> ansi.bold(string)
      Cyan(string) -> acc <> ansi.cyan(string)
      Red(string) -> acc <> ansi.red(string)
      Yellow(string) -> acc <> ansi.yellow(string)
      RedBold(string) -> acc <> ansi.bold(ansi.red(string))
      YellowBold(string) -> acc <> ansi.bold(ansi.yellow(string))
    }
  })
}

/// Convert a parsed Gleam diagnostic into a HTML string! Each token is wrapped
/// in a `<span>` with a class indicating the type of token.
///
/// The class names used are:
///
/// - diagnostic-bold
/// - diagnostic-cyan
/// - diagnostic-red
/// - diagnostic-yellow
/// - diagnostic-red-bold
/// - diagnostic-yellow-bold
///
/// Place the output within a `<pre><code>...</code></pre>` and add styling for
/// these CSS classes to get highlightin on your website. Here's some CSS you
/// could use:
///
/// ```css
/// pre code .diagnostic-bold        { font-weight: bold }
/// pre code .diagnostic-red-bold    { font-weight: bold; color: #ff6262 }
/// pre code .diagnostic-yellow-bold { font-weight: bold; color: #ffd596 }
/// pre code .diagnostic-cyan        { color: #9ce7ff }
/// pre code .diagnostic-red         { color: #ff6262 }
/// pre code .diagnostic-yellow      { color: #ffd596 }
/// ```
///
/// If you wish to use some other format see `to_tokens`.
///
pub fn to_html(diagnostic: Diagnostic) -> String {
  let span = fn(acc, s, class) {
    acc <> "<span class=" <> class <> ">" <> houdini.escape(s) <> "</span>"
  }
  diagnostic
  |> to_tokens
  |> list.fold("", fn(acc, token) {
    case token {
      Plain(s) -> acc <> s
      PlainBold(s) -> span(acc, s, "diagnostic-bold")
      Cyan(s) -> span(acc, s, "diagnostic-cyan")
      Red(s) -> span(acc, s, "diagnostic-red")
      Yellow(s) -> span(acc, s, "diagnostic-yellow")
      RedBold(s) -> span(acc, s, "diagnostic-red-bold")
      YellowBold(s) -> span(acc, s, "diagnostic-yellow-bold")
    }
  })
}

/// Parse a Gleam diagnostic from a string that has been printed to the
/// terminal.
///
pub fn parse(diagnostic: String) -> Result(Diagnostic, Nil) {
  let splitter = splitter.new(["^", "╭", "│", "╰"])
  let in = string.trim_start(diagnostic)

  // warning: Unused variable
  //
  use #(level, in) <- result.try(case in {
    "error: " <> in -> Ok(#(ErrorLevel, in))
    "warning: " <> in -> Ok(#(WarningLevel, in))
    _ -> Error(Nil)
  })
  use #(title, in) <- result.try(string.split_once(in, "\n"))
  //   ┌─ /Users/louis/src/gleam/ernest/src/ernest.gleam:33:9
  //
  use #(gutter, in) <- result.try(string.split_once(in, "┌"))
  use #(_, in) <- result.try(string.split_once(in, " "))
  use #(path, in) <- result.try(string.split_once(in, ":"))
  use #(line, in) <- result.try(string.split_once(in, ":"))
  use #(column, in) <- result.try(string.split_once(in, "\n"))

  //   │
  use #(_, in) <- result.try(string.split_once(in, "\n"))

  // 4 │   println("Hello, World!")
  //   │   ^^^^^^^
  use #(code, in) <- result.try(parse_code(in, splitter, []))

  use line <- result.try(int.parse(line))
  use column <- result.try(int.parse(column))
  let gutter_size = string.code_unit_size(gutter)

  Ok(Diagnostic(
    level:,
    title:,
    path:,
    line:,
    column:,
    gutter_size:,
    code:,
    text: in,
  ))
}

fn parse_code(
  in: String,
  splitter: Splitter,
  code: List(CodeLine),
) -> Result(#(List(CodeLine), String), Nil) {
  case in {
    "" -> Ok(#(list.reverse(code), ""))

    "\n" <> in -> Ok(#(list.reverse(code), in))

    // A line in the code section
    //
    // 4 │   println("Hello, World!")
    //   │   ^^^^^^^
    //
    _ -> {
      use #(gutter, in) <- result.try(string.split_once(in, "│"))
      let #(line, in) = string.split_once(in, "\n") |> result.unwrap(#(in, ""))
      let #(before, highlight, after) = parse_line(line, splitter)
      let code_line = CodeLine(gutter:, before:, highlight:, after:)

      parse_code(in, splitter, add_line(code_line, code))
    }
  }
}

fn add_line(line: CodeLine, lines: List(CodeLine)) -> List(CodeLine) {
  case line.highlight, lines {
    "^" <> _, [CodeLine(gutter, src, "", ""), ..lines] -> {
      let before_size = string.length(line.before)
      let highlight_size = string.length(line.highlight)
      let before = string.slice(src, 0, before_size)
      let highlight = string.slice(src, before_size, highlight_size)
      let after = string.drop_start(src, before_size + highlight_size)
      let previous = CodeLine(gutter:, before:, highlight:, after:)
      [line, previous, ..lines]
    }

    "╭" <> _, [CodeLine(gutter, src, "", ""), ..lines] -> {
      let before_size =
        string.length(line.before) + string.length(line.highlight) - 1
      let before = string.slice(src, 0, before_size)
      let highlight = string.drop_start(src, before_size)
      let previous = CodeLine(gutter:, before:, highlight:, after: "")
      [line, previous, ..lines]
    }

    _, _ -> [line, ..lines]
  }
}

fn parse_line(in: String, splitter: Splitter) -> #(String, String, String) {
  case splitter.split_before(splitter, in) {
    #(before, "^" <> _ as in)
    | #(before, "│" <> _ as in)
    | #(before, "╰" <> _ as in) -> {
      #(before, in, "")
    }

    #(before, "╭" <> _ as in) -> {
      case string.split_once(in, " ") {
        Ok(#(carets, rest)) -> #(before, carets, " " <> rest)
        Error(_) -> #(before, in, "")
      }
    }

    #(_, _) -> #(in, "", "")
  }
}
