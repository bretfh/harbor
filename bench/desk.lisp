(require :asdf)
(handler-bind ((warning #'muffle-warning))
  (asdf:load-system :harbor/all))

(defpackage #:harbor/desk-shot (:use #:cl))
(in-package #:harbor/desk-shot)

(defparameter +width+ (parse-integer (or (uiop:getenv "WIDTH") "1280")))
(defparameter +height+ (parse-integer (or (uiop:getenv "HEIGHT") "800")))

(defun canvas-on (context)
  (make-instance 'harbor/paint:canvas :context context :size 12))

(defun lay-and-paint (tree m x y width height &optional point)
  (cl-cairo2:save cl-cairo2:*context*)
  (cl-cairo2:translate (float x 1d0) (float y 1d0) cl-cairo2:*context*)
  (harbor/ui:with-pass
    (harbor/ui:with-faces
      (harbor/ui:restyle tree)
      (harbor/ui:measure tree m width height)
      (harbor/ui:lay tree m 0 0 width height)
      (when (and point (harbor/ui:hover tree (second point) (first point)))
        (harbor/ui:restyle tree))
      (harbor/ui:paint tree m)))
  (cl-cairo2:restore cl-cairo2:*context*))

(defun measured (tree m)
  (harbor/ui:with-pass
    (harbor/ui:with-faces
      (harbor/ui:restyle tree)
      (harbor/ui:measure tree m +width+ +height+))))

(defun surface-at (s m)
  (let ((tree (harbor/graph:value (harbor/ui:tree s))))
    (when tree
      (multiple-value-bind (w h) (measured tree m)
        (setf (harbor/graph:value (harbor/ui:size s)) (list :width w :height h)))
      (multiple-value-bind (x y width height)
          (harbor/ui:anchor-rect (harbor/graph:value (harbor/ui:where s)) (list 0 0 +width+ +height+))
        (lay-and-paint tree m x y width height)))))

(defun crop (s x y width height)
  (cl-cairo2:surface-flush s)
  (let* ((data (cl-cairo2:image-surface-get-data s :pointer-only t))
         (stride (cl-cairo2:image-surface-get-stride s))
         (out (make-array (* width height 4) :element-type (quote (unsigned-byte 8)))))
    (dotimes (row height)
      (dotimes (i (* 4 width))
        (setf (aref out (+ (* row width 4) i))
              (cffi:mem-aref data :uint8 (+ (* (+ y row) stride) (* 4 x) i)))))
    (list :width width :height height :pixels out)))

(defun a-window (id title app x y width height)
  (let ((it (make-instance 'harbor/wm:window :of nil :id id)))
    (setf (harbor:window-title it) title (harbor:window-app-id it) app
          (harbor:window-x it) x (harbor:window-y it) y
          (harbor:window-width it) width (harbor:window-height it) height
          (harbor:window-floating-p it) t
          (harbor:window-decoration it) :server)
    it))

(defun window-at (w m front)
  (setf (harbor/graph:value (harbor/graph:place 'harbor:current-window)) front)
  (dolist (d (harbor:decorations))
    (when (and (eq :below (harbor/wm::decoration-side d)) (harbor/wm::%wanted w d))
      (destructuring-bind (x y width height) (harbor/wm::%where-placed w d)
        (lay-and-paint (funcall (harbor/wm::decoration-builds d) w) m
                       (+ (harbor:window-x w) x) (+ (harbor:window-y w) y) width height))))
  (cl-cairo2:set-source-rgb (/ 243 255d0) (/ 241 255d0) (/ 236 255d0))
  (cl-cairo2:rectangle (float (harbor:window-x w) 1d0) (float (harbor:window-y w) 1d0)
                       (float (harbor:window-width w) 1d0) (float (harbor:window-height w) 1d0))
  (cl-cairo2:fill-path)
  (dolist (d (harbor:decorations))
    (when (and (eq :above (harbor/wm::decoration-side d)) (harbor/wm::%wanted w d))
      (destructuring-bind (x y width height) (harbor/wm::%where-placed w d)
        (lay-and-paint (funcall (harbor/wm::decoration-builds d) w) m
                       (+ (harbor:window-x w) x) (+ (harbor:window-y w) y) width height
                       (and (eq w front) (string= "title" (harbor/wm::decoration-name d))
                            (plusp (length (or (uiop:getenv "HOVER") "")))
                            (list 30 13)))))))

(let* ((out (or (uiop:getenv "OUT") "/tmp/harbor-desk.png"))
       (s (cl-cairo2:create-image-surface :argb32 +width+ +height+))
       (cl-cairo2:*context* (cl-cairo2:create-context s))
       (m (canvas-on cl-cairo2:*context*)))
  (harbor:load-desk)
  (let* ((back (a-window 1 "notes.org" "emacs" 120 140 640 420))
         (front (a-window 2 "bfh@framework: ~" "Alacritty" 520 260 620 380)))
    (setf (harbor/graph:value (harbor/graph:place 'harbor:windows)) (list back front))
    (dolist (name '("desktop" "menubar" "dock"))
      (let ((it (harbor/ui:surface name)))
        (when (and it (not (string= name "menubar")) (not (string= name "dock")))
          (surface-at it m))))
    (window-at back m front)
    (window-at front m front)
    (dolist (name '("menubar" "dock"))
      (surface-at (harbor/ui:surface name) m))
    (when (plusp (length (or (uiop:getenv "MENU") "")))
      (harbor:popup "window" (funcall (find-symbol "WINDOW-MENU" :harbor/user)) :x 104 :y 26)
      (surface-at (harbor/ui:surface "popup") m)))
  (when (plusp (length (or (uiop:getenv "MOTION") "")))
    (let* ((u (find-package :harbor/user))
           (front (second (harbor/graph:value (harbor/graph:place (quote harbor:windows)))))
           (shot (crop s 520 234 620 406)))
      (setf (gethash front (symbol-value (find-symbol "*SHOTS*" u))) shot
            (harbor:window-minimized-p front) t
            (harbor:window-minimized-at front) 1)
      (harbor/graph:touch (harbor/graph:place (quote harbor:windows)))
      (setf (harbor/graph:value (symbol-value (find-symbol "*FLIGHT*" u)))
            (list :shot shot :from (list 520 234 620 406)
                  :to (funcall (find-symbol "DOCK-TARGET" u)) :at 0.55))
      (surface-at (harbor/ui:surface "dock") m)
      (surface-at (harbor/ui:surface "flight") m)))
  (dolist (name (uiop:split-string (or (uiop:getenv "SHOW") "") :separator '(#\Space)))
    (let ((it (and (plusp (length name)) (harbor/ui:surface name))))
      (when it (surface-at it m))))
  (let ((name (uiop:getenv "APP")))
    (when (plusp (length (or name "")))
      (let* ((surface (harbor/ui:surface name))
             (app (harbor:app-named name))
             (width (or (harbor/ui:width surface) 640))
             (height (or (harbor/ui:height surface) 480))
             (win (a-window 9 (harbor:app-title app) "harbor"
                            (floor (- +width+ width) 2) 120 width height))
             (focus (uiop:getenv "FOCUS")))
        (setf (harbor/graph:value (harbor/graph:place 'harbor:windows))
              (append (harbor/graph:value (harbor/graph:place 'harbor:windows)) (list win)))
        (when (plusp (length (or (uiop:getenv "SHEET") "")))
          (harbor:ask (uiop:getenv "SHEET") :app app
                      :detail "Harbor keeps the windows you have open; unsaved work in other apps is theirs to keep."
                      :commands '(("Cancel" nil) ("Log Out" nil :primary))))
        (when (plusp (length (or focus "")))
          (setf (harbor/graph:value (harbor/kit::focus-cell app)) focus)
          (harbor/graph:value (harbor/ui:tree surface))
          (when (plusp (length (or (uiop:getenv "ACTIVATE") "")))
            (harbor:activate app)))
        (window-at win m win)
        (lay-and-paint (harbor/graph:value (harbor/ui:tree surface)) m
                       (harbor:window-x win) (harbor:window-y win) width height))))
  (cl-cairo2:surface-write-to-png s out)
  (format t "~&wrote ~a~%" out))
