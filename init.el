;;; init.el --- Personal configuration -*- lexical-binding: t; -*-

(defvar nm/init-loaded nil
  "Non-nil once init.el has run to completion.")

(when (version< emacs-version "30")
  (error "This configuration requires Emacs 30 or later"))

;;;; Custom file -- Quarantines changes set within Emacs to untracked file

(setopt custom-file (expand-file-name "custom.el" user-emacs-directory))
(load custom-file 'noerror 'nomessage)

;;;; Platform
;; Predicates for machine-specific configuration.

(defconst nm/linux-p   (eq system-type 'gnu/linux))
(defconst nm/macos-p   (eq system-type 'darwin))
(defconst nm/windows-p (eq system-type 'windows-nt))

;;;; Backups and auto-saves -- Backups and auto-saves live in .config

;; Make the directories. The t in make-directory makes it safe for startup
(dolist (dir '("backups/" "auto-saves/"))
  (make-directory (expand-file-name dir user-emacs-directory) t))

;; Backups can become a file graveyard. Consider running the following:
;; find ~/.config/emacs/backups -type f -mtime +90 -delete
(setopt backup-directory-alist
        `(("." . ,(expand-file-name "backups/" user-emacs-directory)))
        auto-save-file-name-transforms
        `((".*" ,(expand-file-name "auto-saves/" user-emacs-directory) t))
        backup-by-copying t
        version-control t
        delete-old-versions t
        kept-new-versions 6
        kept-old-versions 2)

;;;; Interface -- Consider these optional

;; C-h t for tutorial and C-h r for the manual, in case you forget
(setopt inhibit-startup-screen t     ; skip the splash buffer
        initial-scratch-message nil  ; empty *scratch*, no boilerplate
        ring-bell-function #'ignore  ; silence the terminal bell
        use-short-answers t)         ; y/n instead of typing "yes"

(column-number-mode 1)               ; column position in the mode line

;;;; Persistence -- Keep history, reopen files

(savehist-mode 1)     ; minibuffer history persists over restarts
(save-place-mode 1)   ; reopen files at the position you left
(recentf-mode 1)      ; track recently visited files

(setopt global-auto-revert-non-file-buffers t)
(global-auto-revert-mode 1)

;;;; Editing defaults
;; Global baseline. Per-mode exceptions live in their own sections

(setq-default indent-tabs-mode nil) ; Most things should use spaces

(setopt require-final-newline t)

;;;; Writing defaults -- White space has meaning

;; Sentences no longer have to end with two spaces (e.g. and Dr. are sentences)
(setopt sentence-end-double-space nil)

;; Text is distinct from prose. All text is wrapped, only prose gets tabs.
(defun nm/text-setup ()
  "Wrapping for all text-derived buffers."
  (visual-line-mode 1)
  (visual-wrap-prefix-mode 1))

;; There used to be a function nm/prose-setup here to make tabs mean tabs
;; Alas, tabs are overloaded in most markdown formats, so I must adapt my
;; methods to the whims of people who hate real writers. Revisit sometime.

(add-hook 'text-mode-hook #'nm/text-setup)

;;;; Packages

(require 'use-package)

;; Install anything declared with use-package that isn't present
(setopt use-package-always-ensure t)

;;;; Packages -- Markdown

(use-package markdown-mode
  :mode ("\\.md\\'" . markdown-mode)
  :custom
  (markdown-command "pandoc")                ; used by preview/export only
  (markdown-list-indent-width 4)
  (markdown-fontify-code-blocks-natively t)
  (markdown-asymmetric-header t))            ; ## heading, not ## Heading ##

;;;; Packages -- Writing environment

(use-package olivetti
  :custom (olivetti-body-width 80))

(defvar nm/prose-mode-hooks '(markdown-mode-hook org-mode-hook)
  "Hooks for modes treated as prose rather than markup.")

(defun nm/prose-display-setup ()
  "Reading width and proportional font for prose buffers, including markdown."
  (olivetti-mode 1)
  (variable-pitch-mode 1))

(dolist (hook nm/prose-mode-hooks)
  (add-hook hook #'nm/prose-display-setup))

;;;; Packages -- Minibuffer

(use-package vertico
  :init (vertico-mode 1)
  (vertico-multiform-mode 1)
  :config
  (add-to-list 'vertico-multiform-categories
               '(jinx grid (vertico-grid-annotate .  20) (vertico-count . 4))))

(use-package marginalia
  :init (marginalia-mode 1))

(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles basic partial-completion)))))

;;;; Packages -- Version control

(use-package magit
  :bind ("C-x g" . magit-status))

;;;; Packages -- Proofing

(use-package jinx
  :unless nm/windows-p
  :hook (emacs-startup . global-jinx-mode)
  :bind (("M-$"   . jinx-correct)
         ("C-M-$" . jinx-languages)))

;; Make sure Markdown footnotes still get checked
(with-eval-after-load 'jinx
  (setf (alist-get 'markdown-mode jinx-exclude-faces)
        (remq 'markdown-url-face
              (alist-get 'markdown-mode jinx-exclude-faces))))

;;;; Packages -- Appearance

(use-package ef-themes)

;; ef-elea narrowly won out over ef-dream/ef-reverie
(use-package auto-dark
  :custom (auto-dark-themes '((ef-elea-dark) (ef-elea-light)))
  :init (auto-dark-mode 1))

;;;; Appearance -- Fonts

(defvar nm/font-height
  (cond (nm/macos-p   140)
        (nm/windows-p 120)
        (t            120))
  "Default face height in 1/10 pt. Screen densities differ per machine.")

(defun nm/first-available-font (fonts)
  "Return the first family in FONTS that exists on this system."
  (seq-find (lambda (f) (member f (font-family-list))) fonts))

;; Change order according to taste
(let ((mono (nm/first-available-font
             '("Menlo" "Monaco" "JetBrains Mono" "Adwaita Mono" "Cascadia Code"
               "IBM Plex Mono" "Source Code Pro" "Noto Sans Mono"
               "DejaVu Sans Mono" "Consolas" "Monaspace Neon"
               "Aporetic Sans Mono" "Iosevka" "monospace")))
      (prose (nm/first-available-font
              '("Courier New" "Courier Prime" "Baskerville" "Libre Baskerville"
                "Libre Caslon Text" "Helvetica Neue" "Source Sans 3"
                "Adwaita Sans" "Aporetic Sans" "IBM Plex Sans" "Noto Sans"
                "DejaVu Sans" "sans-serif"))))

  (when mono
    (set-face-attribute 'default nil :family mono :height nm/font-height)
    (set-face-attribute 'fixed-pitch nil :family mono))
  (when prose
    (set-face-attribute 'variable-pitch nil :family prose)))

;;;; Did it all work?

(setq nm/init-loaded t)
