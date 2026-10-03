# ernest

A highlighter for Gleam warnings and errors

[![Package Version](https://img.shields.io/hexpm/v/ernest)](https://hex.pm/packages/ernest)
[![Hex Docs](https://img.shields.io/badge/hex-docs-ffaff3)](https://ernest.hexdocs.pm/)

```sh
gleam add ernest@1
```
```gleam
import ernest

pub fn diagnostic_to_html(content: String) -> String {
  case ernest.parse(content) {
    // The diagnostic parsed successfully, convert it to colourful HTML
    Ok(diagnostic) ->
      "<pre><code>" <> ernest.to_html(diagnostic) <> "</pre></code>"

    // This doesn't seem to be a diagnostic, pass it through as-is.
    Error(Nil) -> "<pre><code>" <> content <> "</pre></code>"
  }
}
```

Further documentation can be found at <https://ernest.hexdocs.pm/>.
