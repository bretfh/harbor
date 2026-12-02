(in-package #:harbor/dev)

(defun %copies (line)
  (lambda (value) (sh:feed line (princ-to-string value)) t))

(defdevice clip :describes "the desktop's clipboard")

(defdriver clip (:needs "wl-paste" :tails '("wl-paste --watch echo"))
  (text :reads  (non-empty (sh:sh "wl-paste --no-newline 2>/dev/null"))
        :writes (%copies "wl-copy")))

(defdriver clip (:needs "xclip" :every 2)
  (text :reads  (non-empty
                 (sh:sh "xclip -o -selection clipboard 2>/dev/null"))
        :writes (%copies "xclip -i -selection clipboard")))
