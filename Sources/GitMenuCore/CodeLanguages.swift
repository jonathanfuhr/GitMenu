// Erzeugt von scripts/make-code-languages.mjs – nicht von Hand ändern.
// Quelle: VS Code Counter (uctakeoff.vscode-counter-3.8.1) und die Sprachdefinitionen von VS Code.
//
// MIT License
//
// Copyright (c) 2018 Kentaro Ushiyama
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

extension CodeLanguage {
    /// In der Reihenfolge, in der VS Code Counter sie einliest: Bei gleicher Endung gewinnt die spätere.
    static let all: [CodeLanguage] = [
        CodeLanguage(
            name: "C++",
            extensions: [".cpp", ".cppm", ".cc", ".ccm", ".cxx", ".cxxm", ".c++", ".c++m", ".hpp", ".hh", ".hxx", ".h++", ".h", ".ii", ".ino", ".inl", ".ipp", ".ixx", ".tpp", ".txx", ".hpp.in", ".h.in", ".mpp", ".mxx"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("R(\"", "\")")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "JavaScript",
            extensions: [".js", ".es6", ".mjs", ".cjs", ".pac"],
            filenames: ["jakefile"],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\""), ("${", "}")]
        ),
        CodeLanguage(
            name: "TypeScript",
            extensions: [".ts", ".cts", ".mts"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\""), ("${", "}")]
        ),
        CodeLanguage(
            name: "JavaScript JSX",
            extensions: [".jsx"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("{/*", "*/}"), ("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\""), ("${", "}")]
        ),
        CodeLanguage(
            name: "TypeScript JSX",
            extensions: [".tsx"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("{/*", "*/}"), ("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\""), ("${", "}")]
        ),
        CodeLanguage(
            name: "Batch",
            extensions: [".bat", ".cmd"],
            filenames: [],
            lineComments: ["::", "REM", "@REM", "rem", "@rem", "@REM "],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Python",
            extensions: [".py", ".rpy", ".pyw", ".cpy", ".gyp", ".gypi", ".pyi", ".ipy", ".pyt"],
            filenames: ["sconstruct", "sconscript"],
            lineComments: ["#"],
            blockComments: [("\"\"\"", "\"\"\"")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("r\"", "\""), ("R\"", "\""), ("u\"", "\""), ("U\"", "\""), ("f\"", "\""), ("F\"", "\""), ("b\"", "\""), ("B\"", "\""), ("'", "'"), ("r'", "'"), ("R'", "'"), ("u'", "'"), ("U'", "'"), ("f'", "'"), ("F'", "'"), ("b'", "'"), ("B'", "'"), ("`", "`")],
            blockStringAsComment: true
        ),
        CodeLanguage(
            name: "Clojure",
            extensions: [".clj", ".cljs", ".cljc", ".cljx", ".clojure", ".edn"],
            filenames: [],
            lineComments: [";;"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "CoffeeScript",
            extensions: [".coffee", ".cson", ".iced"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("###", "###")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "JSON with Comments",
            extensions: [".code-workspace", ".language-configuration.json", ".icon-theme.json", ".color-theme.json", ".jsonc", ".eslintrc", ".eslintrc.json", ".jsfmtrc", ".jshintrc", ".swcrc", ".hintrc", ".babelrc", ".toolset.jsonc"],
            filenames: ["settings.json", "launch.json", "tasks.json", "mcp.json", "keybindings.json", "extensions.json", "argv.json", "profiles.json", "devcontainer.json", ".devcontainer.json", "babel.config.json", "bun.lock", ".babelrc.json", ".ember-cli", "typedoc.json", "tsconfig.json", "jsconfig.json", ".eslintrc.json"],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`")]
        ),
        CodeLanguage(
            name: "JSON",
            extensions: [".code-profile", ".json", ".bowerrc", ".jscsrc", ".webmanifest", ".js.map", ".css.map", ".ts.map", ".har", ".jslintrc", ".jsonld", ".geojson", ".ipynb", ".vuerc", ".tsbuildinfo", ".producer"],
            filenames: ["composer.lock", ".watchmanconfig", "pipfile.lock"],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`")]
        ),
        CodeLanguage(
            name: "C",
            extensions: [".c", ".i"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "CUDA C++",
            extensions: [".cu", ".cuh"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "C#",
            extensions: [".cs", ".csx", ".cake"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "CSS",
            extensions: [".css"],
            filenames: [],
            lineComments: [],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Dart",
            extensions: [".dart"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`")]
        ),
        CodeLanguage(
            name: "Diff",
            extensions: [".diff", ".patch", ".rej"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("#", " ")],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Docker",
            extensions: [".dockerfile", ".containerfile"],
            filenames: ["dockerfile", "containerfile"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Ignore",
            extensions: [".gitignore_global", ".gitignore", ".git-blame-ignore-revs", ".npmignore", ".eslintignore"],
            filenames: [".vscodeignore"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`"), ("/**", " */")]
        ),
        CodeLanguage(
            name: "F#",
            extensions: [".fs", ".fsi", ".fsx", ".fsscript"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("(*", "*)")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Git Commit Message",
            extensions: [],
            filenames: ["commit_editmsg", "merge_msg"],
            lineComments: ["#"],
            blockComments: [("#", " ")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`"), ("/**", " */")]
        ),
        CodeLanguage(
            name: "Git Rebase Message",
            extensions: [],
            filenames: ["git-rebase-todo"],
            lineComments: ["#"],
            blockComments: [("#", " ")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`"), ("/**", " */")]
        ),
        CodeLanguage(
            name: "Go",
            extensions: [".go"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("`", "`"), ("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Groovy",
            extensions: [".groovy", ".gvy", ".gradle", ".jenkinsfile", ".nf"],
            filenames: ["jenkinsfile"],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Handlebars",
            extensions: [".handlebars", ".hbs", ".hjs"],
            filenames: [],
            lineComments: [],
            blockComments: [("{{!--", "--}}")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "HLSL",
            extensions: [".hlsl", ".hlsli", ".fx", ".fxh", ".vsh", ".psh", ".cginc", ".compute"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "HTML",
            extensions: [".html", ".htm", ".shtml", ".xhtml", ".xht", ".mdoc", ".jsp", ".asp", ".aspx", ".jshtm", ".volt", ".ejs", ".rhtml"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Ini",
            extensions: [".ini"],
            filenames: [".flake8", ".pep8", ".pylintrc", ".pypirc"],
            lineComments: [";"],
            blockComments: [(";", " ")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Properties",
            extensions: [".conf", ".properties", ".cfg", ".directory", ".gitattributes", ".gitconfig", ".gitmodules", ".editorconfig", ".repo", ".npmrc"],
            filenames: ["gitconfig", ".env"],
            lineComments: ["#"],
            blockComments: [("#", " ")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Java",
            extensions: [".java", ".jav"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "JSON Lines",
            extensions: [".jsonl", ".ndjson"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`")]
        ),
        CodeLanguage(
            name: "Code Snippets",
            extensions: [".code-snippets"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\""), ("`", "`")]
        ),
        CodeLanguage(
            name: "Julia",
            extensions: [".jl"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("#=", "=#")],
            blockStrings: [],
            lineStrings: [("`", "`"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Julia Markdown",
            extensions: [".jmd"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "TeX",
            extensions: [".sty", ".cls", ".bbx", ".cbx"],
            filenames: [],
            lineComments: ["%"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\\left(", "\\right)"), ("\\left[", "\\right]"), ("\\left\\{", "\\right\\}"), ("\\bigl(", "\\bigr)"), ("\\bigl[", "\\bigr]"), ("\\bigl\\{", "\\bigr\\}"), ("\\Bigl(", "\\Bigr)"), ("\\Bigl[", "\\Bigr]"), ("\\Bigl\\{", "\\Bigr\\}"), ("\\biggl(", "\\biggr)"), ("\\biggl[", "\\biggr]"), ("\\biggl\\{", "\\biggr\\}"), ("\\Biggl(", "\\Biggr)"), ("\\Biggl[", "\\Biggr]"), ("\\Biggl\\{", "\\Biggr\\}"), ("\\(", "\\)"), ("\\[", "\\]"), ("\\{", "\\}"), ("`", "'")]
        ),
        CodeLanguage(
            name: "LaTeX",
            extensions: [".tex", ".ltx", ".ctx"],
            filenames: [],
            lineComments: ["%"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\\left(", "\\right)"), ("\\left[", "\\right]"), ("\\left\\{", "\\right\\}"), ("\\bigl(", "\\bigr)"), ("\\bigl[", "\\bigr]"), ("\\bigl\\{", "\\bigr\\}"), ("\\Bigl(", "\\Bigr)"), ("\\Bigl[", "\\Bigr]"), ("\\Bigl\\{", "\\Bigr\\}"), ("\\biggl(", "\\biggr)"), ("\\biggl[", "\\biggr]"), ("\\biggl\\{", "\\biggr\\}"), ("\\Biggl(", "\\Biggr)"), ("\\Biggl[", "\\Biggr]"), ("\\Biggl\\{", "\\Biggr\\}"), ("\\(", "\\)"), ("\\[", "\\]"), ("\\{", "\\}"), ("`", "'")]
        ),
        CodeLanguage(
            name: "BibTeX",
            extensions: [".bib"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Less",
            extensions: [".less"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Log",
            extensions: [".log", ".*.log.?"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Lua",
            extensions: [".lua"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("--[[", "]]")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Makefile",
            extensions: [".mak", ".mk"],
            filenames: ["makefile", "gnumakefile", "ocamlmakefile"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Markdown",
            extensions: [".md", ".mkd", ".mdwn", ".mdown", ".markdown", ".markdn", ".mdtxt", ".mdtext", ".workbook", ".copilotmd", ".mkdn", ".litcoffee", ".ron", ".ronn"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("<", ">")]
        ),
        CodeLanguage(
            name: "WebAssembly Text Format",
            extensions: [".wat", ".wasm"],
            filenames: [],
            lineComments: [";;"],
            blockComments: [("(; ", " ;)")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Objective-C",
            extensions: [".m"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Objective-C++",
            extensions: [".mm"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Perl",
            extensions: [".pl", ".pm", ".pod", ".t", ".psgi"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "Raku",
            extensions: [".raku", ".rakumod", ".rakutest", ".rakudoc", ".nqp", ".p6", ".pl6", ".pm6"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "PHP",
            extensions: [".php", ".php4", ".php5", ".phtml", ".ctp"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "PowerShell",
            extensions: [".ps1", ".psm1", ".psd1", ".pssc", ".psrc"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("<#", "#>")],
            blockStrings: [],
            lineStrings: [("@'", "\n'@"), ("@\"", "\n\"@"), ("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Prompt",
            extensions: [".prompt.md", ".copilot-instructions.md"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("<", ">")]
        ),
        CodeLanguage(
            name: "Instructions",
            extensions: [".instructions.md", ".copilot-instructions.md"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("<", ">")]
        ),
        CodeLanguage(
            name: "Pug",
            extensions: [".pug", ".jade"],
            filenames: [],
            lineComments: ["//-"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "R",
            extensions: [".r", ".rhistory", ".rprofile", ".rt"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("`", "`"), ("\"", "\""), ("'", "'"), ("%", "%")]
        ),
        CodeLanguage(
            name: "Razor",
            extensions: [".cshtml", ".razor"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "reStructuredText",
            extensions: [".rst"],
            filenames: [],
            lineComments: [".."],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("<", ">"), ("'", "'"), ("`", "`"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Ruby",
            extensions: [".rb", ".rbx", ".rjs", ".gemspec", ".rake", ".ru", ".erb", ".podspec", ".rbi"],
            filenames: ["rakefile", "gemfile", "guardfile", "podfile", "capfile", "cheffile", "hobofile", "vagrantfile", "appraisals", "rantfile", "berksfile", "berksfile.lock", "thorfile", "puppetfile", "dangerfile", "brewfile", "fastfile", "appfile", "deliverfile", "matchfile", "scanfile", "snapfile", "gymfile"],
            lineComments: ["#"],
            blockComments: [("=begin", "=end")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "Rust",
            extensions: [".rs"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "SCSS",
            extensions: [".scss"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Search Result",
            extensions: [".code-search"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "ShaderLab",
            extensions: [".shader"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Shell Script",
            extensions: [".sh", ".bash", ".bashrc", ".bash_aliases", ".bash_profile", ".bash_login", ".ebuild", ".eclass", ".profile", ".bash_logout", ".xprofile", ".xsession", ".xsessionrc", ".zsh", ".zshrc", ".zprofile", ".zlogin", ".zlogout", ".zshenv", ".zsh-theme", ".fish", ".ksh", ".csh", ".cshrc", ".tcshrc", ".yashrc", ".yash_profile"],
            filenames: ["apkbuild", "pkgbuild", ".envrc", ".hushlogin", "zshrc", "zshenv", "zlogin", "zprofile", "zlogout", "bashrc_apple_terminal", "zshrc_apple_terminal"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "MS SQL",
            extensions: [".sql", ".dsql", ".sqlbook"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("N'", "'"), ("'", "'")]
        ),
        CodeLanguage(
            name: "Swift",
            extensions: [".swift", ".swiftinterface"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "Visual Basic",
            extensions: [".vb", ".brs", ".vbs", ".bas", ".vba"],
            filenames: [],
            lineComments: ["'"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "XML",
            extensions: [".xml", ".xsd", ".ascx", ".atom", ".axml", ".axaml", ".bpmn", ".cpt", ".csl", ".csproj", ".csproj.user", ".dita", ".ditamap", ".dtd", ".ent", ".mod", ".dtml", ".fsproj", ".fxml", ".iml", ".isml", ".jmx", ".launch", ".menu", ".mxml", ".nuspec", ".opml", ".owl", ".proj", ".props", ".pt", ".publishsettings", ".pubxml", ".pubxml.user", ".rbxlx", ".rbxmx", ".rdf", ".rng", ".rss", ".shproj", ".storyboard", ".svg", ".targets", ".tld", ".tmx", ".vbproj", ".vbproj.user", ".vcxproj", ".vcxproj.filters", ".wsdl", ".wxi", ".wxl", ".wxs", ".xaml", ".xbl", ".xib", ".xlf", ".xliff", ".xpdl", ".xul", ".xoml", ".slnx", ".wixproj"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "XSL",
            extensions: [".xsl", ".xslt"],
            filenames: [],
            lineComments: [""],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "YAML",
            extensions: [".yaml", ".yml", ".eyaml", ".eyml", ".cff", ".yaml-tmlanguage", ".yaml-tmpreferences", ".yaml-tmtheme", ".winget"],
            filenames: [".condarc"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "PostCSS",
            extensions: [".css", ".pcss", ".postcss"],
            filenames: [],
            lineComments: [],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "ASP.NET Razor",
            extensions: [".cshtml", ".razor"],
            filenames: [],
            lineComments: [],
            blockComments: [("@*", "*@")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "SSH Config",
            extensions: [],
            filenames: ["ssh.config"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "GLSL",
            extensions: [".glsl", ".vert", ".vs", ".frag", ".fs"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "CMake",
            extensions: [".cmake"],
            filenames: ["cmakelists.txt"],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "CMake Cache",
            extensions: [],
            filenames: ["cmakecache.txt"],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Kotlin",
            extensions: [".kt", ".kts"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Vue",
            extensions: [".vue"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("<!--", "-->"), ("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Svelte",
            extensions: [".svelte"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("<!--", "-->"), ("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Astro",
            extensions: [".astro"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("<!--", "-->"), ("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Sass",
            extensions: [".sass"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Stylus",
            extensions: [".styl", ".stylus"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Liquid",
            extensions: [".liquid"],
            filenames: [],
            lineComments: [],
            blockComments: [("{% comment %}", "{% endcomment %}"), ("{%- comment -%}", "{%- endcomment -%}"), ("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Twig",
            extensions: [".twig"],
            filenames: [],
            lineComments: [],
            blockComments: [("{#", "#}"), ("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Jinja",
            extensions: [".j2", ".jinja", ".jinja2"],
            filenames: [],
            lineComments: [],
            blockComments: [("{#", "#}"), ("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Blade",
            extensions: [".blade.php"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("{{--", "--}}"), ("<!--", "-->"), ("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Scala",
            extensions: [".scala", ".sc", ".sbt"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Haskell",
            extensions: [".hs", ".lhs", ".hs-boot"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("{-", "-}")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Elm",
            extensions: [".elm"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("{-", "-}")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "PureScript",
            extensions: [".purs"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("{-", "-}")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "OCaml",
            extensions: [".ml", ".mli", ".mll", ".mly", ".eliom", ".eliomi"],
            filenames: ["dune", "dune-project"],
            lineComments: [],
            blockComments: [("(*", "*)")],
            blockStrings: [("{|", "|}")],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "ReScript",
            extensions: [".res", ".resi"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Elixir",
            extensions: [".ex", ".exs", ".eex", ".leex", ".heex", ".sface"],
            filenames: ["mix.lock"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Erlang",
            extensions: [".erl", ".hrl", ".escript", ".app.src"],
            filenames: ["rebar.config"],
            lineComments: ["%"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Racket",
            extensions: [".rkt", ".rktl", ".rktd"],
            filenames: [],
            lineComments: [";"],
            blockComments: [("#|", "|#")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Scheme",
            extensions: [".scm", ".ss", ".sld", ".sps", ".sls"],
            filenames: [],
            lineComments: [";"],
            blockComments: [("#|", "|#")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Lisp",
            extensions: [".lisp", ".lsp", ".cl", ".asd"],
            filenames: [],
            lineComments: [";"],
            blockComments: [("#|", "|#")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Emacs Lisp",
            extensions: [".el"],
            filenames: [".emacs", "init.el"],
            lineComments: [";"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Zig",
            extensions: [".zig", ".zon"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Nim",
            extensions: [".nim", ".nims", ".nimble"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("#[", "]#")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Crystal",
            extensions: [".cr", ".ecr"],
            filenames: ["shard.yml"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Gleam",
            extensions: [".gleam"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Odin",
            extensions: [".odin"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("`", "`")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "D",
            extensions: [".d", ".di"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/"), ("/+", "+/")],
            blockStrings: [("`", "`")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Assembly",
            extensions: [".asm", ".s", ".nasm", ".a51", ".i86"],
            filenames: [],
            lineComments: [";", "#", "//", "@"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Solidity",
            extensions: [".sol"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Terraform",
            extensions: [".tf", ".tfvars", ".hcl", ".nomad"],
            filenames: [],
            lineComments: ["#", "//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Nix",
            extensions: [".nix"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("/*", "*/")],
            blockStrings: [("''", "''")],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Jsonnet",
            extensions: [".jsonnet", ".libsonnet"],
            filenames: [],
            lineComments: ["//", "#"],
            blockComments: [("/*", "*/")],
            blockStrings: [("|||", "|||")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Bicep",
            extensions: [".bicep", ".bicepparam"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [("'''", "'''")],
            lineStrings: [("'", "'")]
        ),
        CodeLanguage(
            name: "Starlark",
            extensions: [".bzl", ".bazel", ".star"],
            filenames: ["build", "build.bazel", "workspace", "workspace.bazel", "module.bazel"],
            lineComments: ["#"],
            blockComments: [("\"\"\"", "\"\"\"")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")],
            blockStringAsComment: true
        ),
        CodeLanguage(
            name: "Meson",
            extensions: [],
            filenames: ["meson.build", "meson.options", "meson_options.txt"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [("'''", "'''")],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "TOML",
            extensions: [".toml"],
            filenames: ["cargo.lock", "pipfile", "poetry.lock", "uv.lock"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [("\"\"\"", "\"\"\""), ("'''", "'''")],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Protocol Buffers",
            extensions: [".proto"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Thrift",
            extensions: [".thrift"],
            filenames: [],
            lineComments: ["//", "#"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "GraphQL",
            extensions: [".graphql", ".graphqls", ".gql"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\"")],
            blockStringAsComment: true
        ),
        CodeLanguage(
            name: "Prisma",
            extensions: [".prisma"],
            filenames: [],
            lineComments: ["///", "//"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Verilog",
            extensions: [".v", ".vh"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "SystemVerilog",
            extensions: [".sv", ".svh"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "VHDL",
            extensions: [".vhd", ".vhdl", ".vho", ".vht"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "WGSL",
            extensions: [".wgsl"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Metal",
            extensions: [".metal"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "QML",
            extensions: [".qml", ".qbs"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "GDScript",
            extensions: [".gd"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [("\"\"\"", "\"\"\"")],
            blockStrings: [("\"\"\"", "\"\"\"")],
            lineStrings: [("\"", "\""), ("'", "'")],
            blockStringAsComment: true
        ),
        CodeLanguage(
            name: "Fortran",
            extensions: [".f90", ".f95", ".f03", ".f08", ".f18", ".f", ".for", ".ftn", ".fpp"],
            filenames: [],
            lineComments: ["!"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "COBOL",
            extensions: [".cbl", ".cob", ".ccp"],
            filenames: [],
            lineComments: ["*>", "*"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Ada",
            extensions: [".adb", ".ads", ".ada", ".gpr"],
            filenames: [],
            lineComments: ["--"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Pascal",
            extensions: [".pas", ".pp", ".dpr", ".dpk", ".lpr"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("{", "}"), ("(*", "*)")],
            blockStrings: [],
            lineStrings: [("'", "'")]
        ),
        CodeLanguage(
            name: "ABAP",
            extensions: [".abap"],
            filenames: [],
            lineComments: ["*", "\""],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("'", "'"), ("`", "`")]
        ),
        CodeLanguage(
            name: "Tcl",
            extensions: [".tcl", ".tk", ".exp"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "AWK",
            extensions: [".awk", ".gawk", ".mawk", ".nawk"],
            filenames: [],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Haxe",
            extensions: [".hx", ".hxml"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Vim Script",
            extensions: [".vim", ".vimrc"],
            filenames: [".vimrc", "_vimrc", ".gvimrc", "_gvimrc"],
            lineComments: ["\""],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("'", "'")]
        ),
        CodeLanguage(
            name: "AutoHotkey",
            extensions: [".ahk", ".ahk2", ".ah2"],
            filenames: [],
            lineComments: [";"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "AppleScript",
            extensions: [".applescript"],
            filenames: [],
            lineComments: ["--", "#"],
            blockComments: [("(*", "*)")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "HTTP",
            extensions: [".http", ".rest"],
            filenames: [],
            lineComments: ["#", "//"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "PlantUML",
            extensions: [".puml", ".plantuml", ".iuml", ".pu", ".wsd"],
            filenames: [],
            lineComments: ["'"],
            blockComments: [("/'", "'/")],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Mermaid",
            extensions: [".mmd", ".mermaid"],
            filenames: [],
            lineComments: ["%%"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\"")]
        ),
        CodeLanguage(
            name: "Dotenv",
            extensions: [".env"],
            filenames: [".env", ".flaskenv", "user-dirs.dirs"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("\"", "\""), ("'", "'")]
        ),
        CodeLanguage(
            name: "Agent",
            extensions: [".agent.md", ".chatmode.md"],
            filenames: [],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("<", ">")]
        ),
        CodeLanguage(
            name: "Skill",
            extensions: [],
            filenames: ["skill.md"],
            lineComments: [],
            blockComments: [("<!--", "-->")],
            blockStrings: [],
            lineStrings: [("<", ">")]
        ),
        CodeLanguage(
            name: "Database Client Log",
            extensions: [".dbclient-log"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "ElasticSearch",
            extensions: [".es"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "CQL",
            extensions: [".cql"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "MQ Consumer(Database Client)",
            extensions: [".consumer"],
            filenames: [],
            lineComments: ["//"],
            blockComments: [("/*", "*/")],
            blockStrings: [],
            lineStrings: [("'", "'"), ("\"", "\"")]
        ),
        CodeLanguage(
            name: "Disassembly",
            extensions: [".disasm"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "pip requirements",
            extensions: [],
            filenames: ["constraints.txt", "requirements.in", "requirements.txt"],
            lineComments: ["#"],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Swift DocC Tutorial",
            extensions: [".tutorial"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: []
        ),
        CodeLanguage(
            name: "Swift GYB",
            extensions: [".swift.gyb"],
            filenames: [],
            lineComments: [],
            blockComments: [],
            blockStrings: [],
            lineStrings: [("%{", "}%"), ("${", "}")]
        ),
    ]
}
