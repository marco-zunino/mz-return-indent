;;; mz-return-indent.el --- Configure Return indentation per major mode  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Marco Zunino (marco.zunino@tutamail.com)
;;
;; Author: Marco Zunino <marco.zunino@tutamail.com>
;; Version: 1.0.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: convenience
;; URL: https://github.com/marco-zunino/mz-return-indent
;; SPDX-License-Identifier: GPL-3.0-or-later
;;
;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.
;;
;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Return Indent is a buffer-local minor mode that lets you configure
;; the behavior of the Return key for individual major modes.  It can
;; use relative indentation, delegate to the current TAB or C-j
;; binding, or use one of Emacs's newline and indentation commands.
;;
;; Shift+Return inserts a newline without invoking the normal Return
;; indentation policy.  The original physical Return bindings are
;; retained; terminal RET (C-m) can be bound separately if desired.
;;
;; Enable in selected buffers with `return-indent-mode' or through
;; major-mode hooks using `return-indent-mode-on'.  To enable automatic
;; activation in suitable new buffers, customize
;; `return-indent-auto-enable' or use `toggle-return-indent-mode'.
;;
;; Originally developed as part of MZEmacs, this package has no
;; external package dependencies.

;;; Code:

(defgroup return-indent nil
  "Customization for `return-indent-mode'."
  :tag "Return and Indent"
  :group 'editing-basics)

(defcustom return-indent-default-function 'return-and-indent
  "Default zero-argument function run by Return when the mode is on."
  :type 'function
  :group 'return-indent)

(make-variable-buffer-local 'return-indent-default-function)

(defcustom return-indent-relative-maybe 'indent-relative-maybe
  "Interactive command used for relative indentation."
  :type 'function
  :group 'return-indent)

(make-variable-buffer-local 'return-indent-relative-maybe)

(defcustom return-indent-return-and-indent-modes nil
  "Major modes where Return runs `return-and-indent'."
  :type '(repeat symbol)
  :group 'return-indent)

(defcustom return-indent-run-control-j-modes '(octave-mode)
  "Major modes where Return runs the C-j binding."
  :type '(repeat symbol)
  :group 'return-indent)

(defcustom return-indent-newline-and-indent-modes nil
  "Major modes where Return runs `newline-and-indent'."
  :type '(repeat symbol)
  :group 'return-indent)

(defcustom return-indent-reindent-then-newline-and-indent-modes nil
  "Major modes where Return runs `reindent-then-newline-and-indent'."
  :type '(repeat symbol)
  :group 'return-indent)

(defcustom return-indent-newline-modes '(fundamental-mode)
  "Major modes where Return runs `newline'.
For Fundamental mode this applies only in file-visiting buffers."
  :type '(repeat symbol)
  :group 'return-indent)

(defcustom return-indent-use-tab-in-prog-modes t
  "Whether to use the current TAB binding in non-text modes.
When nil, use `return-indent-relative-maybe' instead.
Text modes always use relative indentation.
Overridden by `return-indent-inhibit-prog-mode'."
  :type 'boolean
  :group 'return-indent)

(defcustom return-indent-string " RET->IND"
  "Minor mode identification string."
  :type 'string
  :group 'return-indent)

(defcustom return-indent-auto-enable nil
  "Whether to enable Return Indent automatically in suitable buffers.
This applies when a major mode is initialized.  To update existing
buffers as well, use `toggle-return-indent-mode'."
  :type 'boolean
  :group 'return-indent)

(defvar-local return-indent-inhibit nil
  "If non-nil, inhibit automatic activation and use a plain newline.")

(defvar-local return-indent-inhibit-prog-mode nil
  "If non-nil, use relative indentation instead of the TAB binding.")

(defvar return-indent--dispatching nil
  "Non-nil while the Return dispatch command is running.")

(defun return-indent--usable-binding-p (binding)
  "Return non-nil if BINDING can be invoked without direct recursion."
  (and (commandp binding)
       (not (memq binding
		  '(undefined return-indent-return
		    return-indent-run-control-j return-and-indent)))))

(defun return-indent--invoke-binding (binding)
  "Invoke interactive BINDING, including a keyboard macro."
  (if (or (stringp binding) (vectorp binding))
      (execute-kbd-macro binding)
    (call-interactively binding)))

(defun return-indent--relative-indent (was-bol)
  "Perform relative indentation unless WAS-BOL was non-nil."
  (when (and (not was-bol)
	     (return-indent--usable-binding-p return-indent-relative-maybe))
    (return-indent--invoke-binding return-indent-relative-maybe)))

(defun return-and-indent ()
  "Insert a newline and indent it relatively or using the TAB binding.
In an active minibuffer, exit the minibuffer instead.
Respect `return-indent-use-tab-in-prog-modes' and
`return-indent-inhibit-prog-mode'."
  (interactive)
  (if (minibuffer-window-active-p (selected-window))
      (exit-minibuffer)
    (let ((was-bol (bolp)))
      (newline)
      (if (or (derived-mode-p 'text-mode)
	      return-indent-inhibit-prog-mode
	      (not return-indent-use-tab-in-prog-modes))
	  (return-indent--relative-indent was-bol)
	(let ((binding (key-binding (kbd "TAB"))))
	  (if (return-indent--usable-binding-p binding)
	      (return-indent--invoke-binding binding)
	    (return-indent--relative-indent was-bol)))))))

(defun return-indent-newline ()
  "Insert a newline, or complete and exit an active minibuffer."
  (interactive)
  (if (minibuffer-window-active-p (selected-window))
      (minibuffer-complete-and-exit)
    (newline)))

(defun return-indent-run-control-j ()
  "Run the command bound to C-j, or fall back to `return-and-indent'."
  (interactive)
  (let ((binding (key-binding (kbd "C-j"))))
    (if (return-indent--usable-binding-p binding)
	(return-indent--invoke-binding binding)
      (return-and-indent))))

(defvar return-indent-mode-map (make-sparse-keymap)
  "Keymap for `return-indent-mode'.")

(defun return-indent-return (&optional _args)
  "Perform the Return action configured for the current major mode.
The mode-specific lists are tried in the following order:

  `return-indent-return-and-indent-modes'
  `return-indent-run-control-j-modes'
  `return-indent-newline-and-indent-modes'
  `return-indent-reindent-then-newline-and-indent-modes'
  `return-indent-newline-modes'

If none matches, call `return-indent-default-function'.
When `return-indent-inhibit' is non-nil, or when a delegated command
recursively invokes this dispatcher, insert a plain newline.
The optional argument is accepted for compatibility and ignored."
  (interactive)
  (if (or return-indent-inhibit return-indent--dispatching)
      (newline)
    (let ((return-indent--dispatching t))
      (cond
       ((memq major-mode return-indent-return-and-indent-modes)
	(return-and-indent))
       ((memq major-mode return-indent-run-control-j-modes)
	(return-indent-run-control-j))
       ((memq major-mode return-indent-newline-and-indent-modes)
	(newline-and-indent))
       ((memq major-mode return-indent-reindent-then-newline-and-indent-modes)
	(reindent-then-newline-and-indent))
       ((and (memq major-mode return-indent-newline-modes)
	     (or (not (eq major-mode 'fundamental-mode))
		 buffer-file-name))
	(newline))
       ((eq return-indent-default-function 'return-indent-return)
	(return-and-indent))
       ((functionp return-indent-default-function)
	(funcall return-indent-default-function))
       (t
	(user-error "Invalid Return Indent default function: %S"
		    return-indent-default-function))))))

;; Preserve the physical Return and Shift+Return bindings.  Do not bind
;; RET/C-m implicitly, since users may have a separate Control-M command.
(define-key return-indent-mode-map [(return)] #'return-indent-return)
(define-key return-indent-mode-map [(shift return)] #'return-indent-newline)

;;;###autoload
(define-minor-mode return-indent-mode
  "Toggle Return Indent in the current buffer.
Customize the Return action for individual major modes, and use
Shift+Return to insert a newline without the normal Return policy."
  :init-value nil
  :global nil
  :lighter (:eval (if return-indent-inhibit "" return-indent-string))
  :keymap return-indent-mode-map
  :group 'return-indent)

;;;###autoload
(defun return-indent-mode-on ()
  "Enable `return-indent-mode' unless it is inhibited."
  (interactive)
  (unless return-indent-inhibit
    (return-indent-mode 1)
    (when (called-interactively-p 'interactive)
      (message "Return-Indent mode enabled"))))

;;;###autoload
(defun return-indent-mode-off ()
  "Disable `return-indent-mode' in the current buffer."
  (interactive)
  (return-indent-mode -1)
  (when (called-interactively-p 'interactive)
    (message "Return-Indent mode disabled")))

(defun return-indent-inhibit ()
  "Disable and inhibit Return Indent in the current buffer."
  (return-indent-mode -1)
  (setq return-indent-inhibit t))

;; These modes use Return for interaction or navigation rather than
;; ordinary text editing.  None of these packages is a dependency.
(dolist (hook '(comint-mode-hook
		eshell-mode-hook
		occur-mode-hook
		dired-mode-hook
		browse-kill-ring-mode-hook
		org-agenda-mode-hook
		grep-mode-hook
		Info-mode-hook
		ibuffer-mode-hook
		slime-repl-mode-hook
		sldb-mode-hook
		sly-mrepl-mode-hook
		maxima-inferior-mode-hook
		sys-apropos-mode-hook))
  (add-hook hook #'return-indent-inhibit))

(defun return-indent--maybe-enable ()
  "Enable Return Indent in a suitable current buffer.
Avoid automatic activation in internal buffers, minibuffers,
read-only buffers and special-purpose or interactive-shell modes."
  (unless (or return-indent-inhibit
	      (minibufferp)
	      (string-prefix-p " " (buffer-name))
	      buffer-read-only
	      (derived-mode-p 'special-mode 'comint-mode 'eshell-mode))
    (return-indent-mode-on)))

(defun return-indent--auto-enable ()
  "Apply the global automatic-activation preference."
  (when return-indent-auto-enable
    (return-indent--maybe-enable)))

(add-hook 'after-change-major-mode-hook #'return-indent--auto-enable)

;;;###autoload
(defun return-indent-customize ()
  "Customize Return Indent options."
  (interactive)
  (customize-group 'return-indent))

;;;###autoload
(defun toggle-return-indent-mode (&optional do-not-update)
  "Toggle and save the automatic Return Indent preference.
Normally also enable or disable it in existing eligible buffers.
With prefix argument DO-NOT-UPDATE, only change the preference
for buffers initialized subsequently."
  (interactive "P")
  (let ((enabled (not return-indent-auto-enable)))
    (customize-save-variable 'return-indent-auto-enable enabled)
    (unless do-not-update
      (dolist (buffer (buffer-list))
	(with-current-buffer buffer
	  (if enabled
	      (return-indent--maybe-enable)
	    (when return-indent-mode
	      (return-indent-mode -1))))))
    (when (called-interactively-p 'interactive)
      (message "Auto indent mode %s." (if enabled "on" "off")))))

;;;###autoload
(defun toggle-return-indent-use-tab-in-prog-modes ()
  "Toggle and save the mode-specific TAB indentation preference."
  (interactive)
  (customize-save-variable
   'return-indent-use-tab-in-prog-modes
   (not return-indent-use-tab-in-prog-modes))
  (when (called-interactively-p 'interactive)
    (message "Syntactic auto indent mode %s."
	     (if return-indent-use-tab-in-prog-modes "on" "off"))))

(provide 'mz-return-indent)

;;; mz-return-indent.el ends here
