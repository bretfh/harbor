(in-package #:harbor/kit)

(defparameter +harbor+
  '(paper          "#f3f1ec"   ink            "#353535"   muted          "#606060"
    field          "#f7f5f0"   inset          "#ece9e3"   sidebar        "#e0dcd5"
    toolbar-top    "#eeece8"   toolbar-bottom "#e2dfd9"   footer         "#e5e1da"
    title-top      "#dedede"   title-bottom   "#c4c4c4"   title-rule     "#ababab"
    idle-top       "#ededed"   idle-bottom    "#dedede"   idle-ink       "#606060"
    menu-top       "#f4f4f4"   menu-bottom    "#dcdde0"   menu-edge      "#b7b1a8"
    menu-rule      "#d1c9bf"   edge           "#797168"   hover-edge     "#615a53"
    button-top     "#f7f5f0"   button-bottom  "#e5e1dc"
    hover-top      "#f7f5f0"   hover-bottom   "#f0ece7"
    pressed-top    "#c8c1b9"   pressed-bottom "#ded8d1"
    primary-top    "#746c63"   primary-bottom "#59534d"   primary-ink    "#fffaf4"
    primary-edge   "#4c4741"
    restart-top    "#805b28"   restart-bottom "#684820"
    danger-top     "#944e3b"   danger-bottom  "#793e30"
    selection      "#d5ccc0"   marker         "#786a58"   focus          "#90672f"
    control        "#696158"   track          "#cfc8bf"
    segment        "#d1c8bc"   segment-ink    "#403a32"   segment-edge   "#827463"
    candidate      "#d8cbbb"   candidate-ink  "#3f362c"
    invalid        "#a65339"
    attention      "#eee1c9"   attention-ink  "#68491f"   amber          "#c08a2f"
    success        "#dce3d9"   success-ink    "#3e5843"
    disabled       "#e6e6e6"   disabled-ink   "#929292"   disabled-edge  "#cccccc"
    close          "#b98c66"   minimize       "#b9b9b9"   zoom           "#8ba8c8"
    close-down     "#94694a"   minimize-down  "#949494"   zoom-down      "#6585a8"
    light-mark     "#4b3a2b"
    asleep         "#c1beb9"
    dock-top       "#e0deda"   dock-bottom    "#cecbc7"   dock-hover     "#c2bab0"
    running        "#635b52"   harbor         "#2e5c8f"
    console        "#141814"   console-ink    "#d8d8d0"))

(defparameter +more-contrast+
  '(ink "#1f1f1f" muted "#3d3d3d" idle-ink "#3d3d3d" edge "#4f4840" hover-edge "#3a342e"
    title-rule "#7d7d7d" menu-edge "#6f665c" menu-rule "#9a8f82" marker "#4f4232"
    selection "#c9bba8" control "#4a433b" track "#a99f92" segment-edge "#5c5145"
    disabled-ink "#6e6e6e" disabled-edge "#8a8a8a" attention-ink "#4f3613"
    success-ink "#2b4230"))

(defun %over (base changes)
  (let ((it (copy-list base)))
    (loop :for (k v) :on changes :by #'cddr :do (setf (getf it k) v))
    it))

(defparameter +metrics+ '(radius 7 border 1 opacity 1 font "Nunito" font-px 12))
(defparameter +faces+ '((:default :fg ink) (:window :bg paper) (:hover :fg ink :bg selection)
                        (:ring-track :fg menu-rule)))

(defun %accent (base top bottom edge selection segment ink)
  (list 'focus base 'control base 'marker base
        'selection selection 'candidate selection 'candidate-ink ink
        'segment segment 'segment-edge base 'segment-ink ink
        'primary-top top 'primary-bottom bottom 'primary-edge edge))

(defparameter +accents+
  (list (list "harbor" "Harbor" nil nil)
        (list "blue" "Blue" "blue"
              (%accent "#2f6bbd" "#4a86d6" "#2f6bbd" "#285a9e" "#c9daf2" "#cddcf0" "#1f3d66"))
        (list "purple" "Purple" "purple"
              (%accent "#7d45b0" "#9a62cc" "#7d45b0" "#67398f" "#e1d2ef" "#e3d6ef" "#45255f"))
        (list "pink" "Pink" "pink"
              (%accent "#b84673" "#d0628d" "#b84673" "#963a5e" "#f2d3df" "#f2d6e1" "#64243d"))
        (list "red" "Red" "red"
              (%accent "#b33c36" "#cc5852" "#b33c36" "#93302b" "#f1d0ce" "#f1d3d1" "#5f201d"))
        (list "orange" "Orange" "orange"
              (%accent "#c06d22" "#db8a3f" "#c06d22" "#9c5819" "#f5dfca" "#f4e0cc" "#6b3b10"))
        (list "yellow" "Yellow" "yellow"
              (%accent "#b38a1a" "#d8b03e" "#c2961f" "#9f7d17" "#f6ebc4" "#f3e8c4" "#5e4a0e"))
        (list "green" "Green" "green"
              (%accent "#46893f" "#5daa57" "#46893f" "#386f33" "#d5e9d2" "#d6e8d3" "#24461f"))
        (list "graphite" "Graphite" "slate"
              (%accent "#6e6e73" "#8a8a90" "#6e6e73" "#5a5a5e" "#dcdcde" "#dedee0" "#333336"))))

(defun accents () (mapcar (lambda (each) (list (second each) (first each))) +accents+))

(defun %accent-of (name) (or (assoc name +accents+ :test #'string=) (first +accents+)))

(defun %define-themes ()
  (let ((tint (fourth (%accent-of (accent)))))
    (ui:define-theme :harbor (%over +harbor+ tint) +metrics+ +faces+)
    (ui:define-theme :harbor-contrast (%over (%over +harbor+ +more-contrast+) tint)
                     +metrics+ +faces+)))

(%define-themes)

(defun harbor-theme () (if (more-contrast) :harbor-contrast :harbor))

(defun %retheme ()
  (%define-themes)
  (when (member (ui:active) '(:harbor :harbor-contrast))
    (setf (ui:active) (harbor-theme))))

(defun %gtk-accent-css ()
  (flet ((c (role) (ui:color role)))
    (format nil "~{@define-color ~a ~a;~%~}"
            (list "harbor_accent_top" (c :primary-top)
                  "harbor_accent_bottom" (c :primary-bottom)
                  "harbor_accent_edge" (c :primary-edge)
                  "harbor_selection" (c :selection)
                  "harbor_selection_ink" (c :candidate-ink)
                  "harbor_focus" (c :focus)
                  "accent_bg_color" (c :control)
                  "accent_fg_color" (c :primary-ink)
                  "accent_color" (c :marker)
                  "theme_selected_bg_color" (c :control)
                  "theme_selected_fg_color" (c :primary-ink)))))

(defun write-gtk-accent ()
  (let ((config (or (uiop:getenv "XDG_CONFIG_HOME")
                    (format nil "~a/.config" (uiop:getenv "HOME"))))
        (css (%gtk-accent-css)))
    (dolist (version '("gtk-3.0" "gtk-4.0"))
      (ignore-errors
       (let ((file (format nil "~a/~a/harbor-accent.css" config version)))
         (ensure-directories-exist file)
         (with-open-file (out file :direction :output :if-exists :supersede)
           (write-string css out)))))))

(defvar *told-gnome* nil)

(defun %tell-gnome ()
  (let ((gnome (third (%accent-of (accent)))))
    (setf *told-gnome* (or gnome :reset))
    (ignore-errors
     (uiop:launch-program
      (if gnome
          (list "gsettings" "set" "org.gnome.desktop.interface" "accent-color" gnome)
          (list "gsettings" "reset" "org.gnome.desktop.interface" "accent-color"))))))

(g:watch (gethash 'more-contrast *settings*)
         (lambda (subject now) (declare (ignore subject now)) (%retheme) (write-gtk-accent))
         :name 'contrast)

(g:watch (gethash 'accent *settings*)
         (lambda (subject now) (declare (ignore subject now)) (%retheme) (write-gtk-accent) (%tell-gnome))
         :name 'accent)

(defun px (n)
  (format nil "~dpx" (if (larger-text) (round (* n 5) 4) n)))

(defun gradient (from to)
  (format nil "linear-gradient(~a, ~a)" (ui:color from) (ui:color to)))

(defparameter +active-depth+
  "0 0 2px 1px #14243a66, 0 3px 7px #10223a4d, 0 18px 36px #10223a5c")

(defparameter +inactive-depth+
  "0 0 2px 1px #18283d40, 0 2px 5px #12243b33, 0 6px 16px #12243b29")

(defparameter +popup-depth+
  "0 0 2px 1px #14243a40, 0 5px 12px #10223a40")

(defparameter +gnome-accents+
  '(("blue" . "blue") ("teal" . "blue") ("green" . "green") ("yellow" . "yellow")
    ("orange" . "orange") ("red" . "red") ("pink" . "pink") ("purple" . "purple")
    ("slate" . "graphite")))

(defun %heard-from-gnome (gnome)
  (let ((ours (cdr (assoc gnome +gnome-accents+ :test #'equal))))
    (unless (or (null ours)
                (equal gnome *told-gnome*)
                (and (eq *told-gnome* :reset) (equal gnome "blue"))
                (equal ours (accent)))
      (setf *told-gnome* gnome)
      (setf (accent) ours))))

(g:watch (g:place 'harbor/dev::gnome-accent)
         (lambda (subject now) (declare (ignore subject)) (when now (%heard-from-gnome now)))
         :name 'accent-from-gnome)
