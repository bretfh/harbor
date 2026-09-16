(in-package #:sill/dev)

(defun %copies (line)
  (lambda (said) (sh:feed line (princ-to-string said)) t))

(defdevice clip :describes "the desktop's clipboard")

(defdriver clip (:needs "wl-paste" :announces '("wl-paste --watch echo"))
  (text :reads  (%said-or-nothing (sh:sh "wl-paste --no-newline 2>/dev/null"))
        :writes (%copies "wl-copy")))

(defdriver clip (:needs "xclip" :refreshes 2)
  (text :reads  (%said-or-nothing
                 (sh:sh "xclip -o -selection clipboard 2>/dev/null"))
        :writes (%copies "xclip -i -selection clipboard")))
