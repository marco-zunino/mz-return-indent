# mz-return-indent

A configurable minor mode for GNU Emacs that lets you choose how the Return key inserts and indents a new line in different major modes.

Originally developed as part of MZEmacs, `mz-return-indent` is also available as a standalone Emacs Lisp package with no external package dependencies.

## Features

- Relative indentation in text modes.
- Mode-specific indentation using the current `TAB` binding in non-text modes.
- Configurable Return behavior for individual major modes, including the standard Emacs newline and indentation commands.
- `Shift+Return` to insert a newline without using the configured Return indentation policy.
- Optional automatic activation, with exclusions for buffers such as Dired, Info, Eshell and REPLs.
- Independent bindings for the physical Return key and `C-m` in graphical Emacs.

## Installation

Download [mz-return-indent.el](mz-return-indent.el), place it in a directory on your Emacs `load-path`, and add the following to your initialization file:

```elisp
(require 'mz-return-indent)
```

To enable the mode in selected types of buffers, use major-mode hooks, for example:

```elisp
(add-hook 'text-mode-hook #'return-indent-mode-on)
(add-hook 'prog-mode-hook #'return-indent-mode-on)
```

Alternatively, enable automatic activation in suitable buffers:

```elisp
(setq return-indent-auto-enable t)
```

You can also use `M-x return-indent-mode` to toggle the minor mode in the current buffer, or `M-x toggle-return-indent-mode` to toggle and save the automatic activation preference and update existing buffers.

## Customization

Use `M-x return-indent-customize` or `M-x customize-group RET return-indent RET` to access the customization options.

The following lists specify which major modes use each Return action. They are checked in the order shown:

| Option | Return action |
| --- | --- |
| `return-indent-return-and-indent-modes` | `return-and-indent` |
| `return-indent-run-control-j-modes` | The current `C-j` binding |
| `return-indent-newline-and-indent-modes` | `newline-and-indent` |
| `return-indent-reindent-then-newline-and-indent-modes` | `reindent-then-newline-and-indent` |
| `return-indent-newline-modes` | `newline` |

These lists match exact major-mode names. By default, `octave-mode` uses the `C-j` binding, and `fundamental-mode` uses `newline` in file-visiting buffers.

When no list matches, Return calls `return-indent-default-function`, which defaults to `return-and-indent`.

For example, to use the standard `newline-and-indent` command in Emacs Lisp buffers:

```elisp
(add-to-list 'return-indent-newline-and-indent-modes 'emacs-lisp-mode)
```

By default, `return-and-indent` uses relative indentation in modes derived from `text-mode` and the current `TAB` binding in other modes. In the latter case, the action depends on what `TAB` is bound to, which may be a command other than indentation. Set `return-indent-use-tab-in-prog-modes` to `nil` to prefer relative indentation in all modes. The relative indentation command can be customized via `return-indent-relative-maybe`, which defaults to `indent-relative-maybe`.

## Return and C-m

The package deliberately binds the physical Return and Shift+Return keys rather than `RET` (`C-m`). This preserves independent Control-M bindings in graphical Emacs.

If you also want the mode to handle `RET`, for instance when using Emacs in a terminal, add the following after loading the package:

```elisp
(define-key return-indent-mode-map (kbd "RET") #'return-indent-return)
```

Note that this also overrides `C-m` while the minor mode is active.

## License

Copyright (C) 2026 Marco Zunino.

Distributed under the [GNU General Public License, version 3 or later](LICENSE).
