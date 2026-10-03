import birdie
import ernest
import gleeunit

pub fn main() -> Nil {
  gleeunit.main()
}

const warning1 =
  "warning: Unused private constant
   ┌─ /Users/louis/src/gleam/ernest/dev/ernest_dev.gleam:11:1
   │
11 │ const error1 =
   │ ^^^^^^^^^^^^ This private constant is never used
"

const error1 =
  "error: Unknown variable
  ┌─ /path/to/project/src/project.gleam:4:3
  │
4 │   println(\"Hello, World!\")
  │   ^^^^^^^

The name `println` is not in scope here.
Did you mean one of these:

  - io.println
"

const error2 =
  "error: Type mismatch
   ┌─ /Users/louis/src/gleam/ernest/src/ernest.gleam:33:34
   │  
33 │     use #(level, in) <- result.try(case diagnostic {
   │ ╭──────────────────────────────────^
34 │ │     \"error: \" <> in -> #(ErrorLevel, in)
35 │ │     \"warning: \" <> in -> #(WarningLevel, in)
36 │ │     _ -> Error(Nil)
37 │ │   })
   │ ╰───^ Did you mean to wrap this in an `Ok`?

Expected type:

    Result(#(a, String), Nil)

Found type:

    #(Level, String)

"

pub fn to_ansi_0_test() {
  let assert Ok(diagnostic) = ernest.parse(warning1)
  ernest.to_ansi(diagnostic)
  |> birdie.snap("to_ansi_0")
}

pub fn to_ansi_1_test() {
  let assert Ok(diagnostic) = ernest.parse(error1)
  ernest.to_ansi(diagnostic)
  |> birdie.snap("to_ansi_1")
}

pub fn to_ansi_2_test() {
  let assert Ok(diagnostic) = ernest.parse(error2)
  ernest.to_ansi(diagnostic)
  |> birdie.snap("to_ansi_2")
}

pub fn to_html_0_test() {
  let assert Ok(diagnostic) = ernest.parse(warning1)
  ernest.to_html(diagnostic)
  |> birdie.snap("to_html_0")
}

pub fn to_html_1_test() {
  let assert Ok(diagnostic) = ernest.parse(error1)
  ernest.to_html(diagnostic)
  |> birdie.snap("to_html_1")
}

pub fn to_html_2_test() {
  let assert Ok(diagnostic) = ernest.parse(error2)
  ernest.to_html(diagnostic)
  |> birdie.snap("to_html_2")
}
