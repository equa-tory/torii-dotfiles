# Replace
:%s/text/newtext/

| `Space =` | Format: make the buffer (or the selection in visual mode) look normal: JSON, minified code, one-line text |
| `Space /` | Comment / uncomment the line or selection |

## Unity / C# completion

OmniSharp provides Unity component/member suggestions and types from your own scripts.
The desktop package list includes the .NET SDK required to load projects.

Generate the solution/project files in Unity **Edit → Preferences → External Tools**
(**Regenerate project files**, when provided by the installed editor integration).
Regenerate after moving a project between operating systems: assembly paths are machine-specific.
Open a script under that project in Neovim; completion appears while typing.
Use `Ctrl+Space` to request suggestions, `Tab` to accept the selected suggestion,
and `gd` / `K` for definition / documentation. The existing Blink super-tab keymap applies.

Unity must generate a `.sln`, `.slnx` or `.csproj` with valid local Unity assembly references.
The configuration is global; these project files determine each project's available types.
