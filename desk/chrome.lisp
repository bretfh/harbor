(in-package #:harbor/user)

(defparameter +title-height+ 26)
(defparameter +shadow-room+ 40)
(defparameter +menu-height+ 26)
(defparameter +dock-room+ 94)
(defparameter +opening-size+ '(900 . 600))

(setf *mouse-focus-policy* :click
      *window-border-width* 0
      *window-decoration* :prefer-server
      *window-capabilities* '(:maximize :fullscreen :minimize))

(defparameter +shared-classes+ '("steam_proton"))

(defun window-app (w)
  (let ((id (window-app-id w)) (title (window-title w)))
    (if (member id +shared-classes+ :test #'string-equal)
        (if (plusp (length title)) (learn-app title title) "")
        (learn-app id title))))

(defun decorated-p (w) (eq :server (window-decoration w)))

(defun front-p (w) (eq w (current-window)))

(defun shared-class-p (w) (member (window-app-id w) +shared-classes+ :test #'string-equal))

(defvar *focused-once* (make-hash-table :test 'eq :weakness :key :synchronized t))

(defun fullscreen-in-front-p ()
  (let ((it (current-window))) (and it (window-fullscreen-p it))))

(defun focus-when-real (w)
  (when (and (shared-class-p w) (not (gethash w *focused-once*)) (not (fullscreen-in-front-p))
             (>= (window-width w) 320) (>= (window-height w) 200))
    (setf (gethash w *focused-once*) t)
    (window-focus w)))

(add-hook *new-window-hook*
          (lambda (w)
            (setf (window-floating-p w) t)
            (unless (or (shared-class-p w) (fullscreen-in-front-p)) (window-focus w))))

(add-hook *area-hook*
          (lambda (out a)
            (declare (ignore out))
            (area :x (area-x a) :y (area-y a) :width (area-width a)
                  :height (max 1 (- (area-height a) +dock-room+)))))

(defvar *opened* 0)

(defun opening-length (now wanted least most)
  (let ((least (or least 0)) (most (or most 0)))
    (cond ((plusp now) now)
          ((and (plusp most) (<= most wanted)) (max least most))
          (t (max least wanted)))))

(defun opening-place (w)
  (let* ((out (or (window-output w) (first (outputs))))
         (a (if out (output-area out) (area :width 1920 :height 1080)))
         (top (+ (area-y a) +menu-height+ +title-height+ 8))
         (bottom (- (+ (area-y a) (area-height a)) +dock-room+))
         (hints (window-size-hints w))
         (width (min (- (area-width a) 48)
                     (opening-length (window-width w) (car +opening-size+)
                                     (getf hints :min-width) (getf hints :max-width))))
         (height (min (- bottom top)
                      (opening-length (window-height w) (cdr +opening-size+)
                                      (getf hints :min-height) (getf hints :max-height))))
         (parent (window-parent w))
         (step (* 22 (mod (incf *opened*) 8))))
    (if parent
        (values (+ (window-x parent) (round (- (window-width parent) width) 2))
                (+ (window-y parent) (round (- (window-height parent) height) 3))
                width height)
        (values (max (area-x a)
                     (min (+ (area-x a) (round (- (area-width a) width) 2) step)
                          (- (+ (area-x a) (area-width a)) width)))
                (min (+ top step) (max top (- bottom height)))
                width height))))

(defvar *opened-fullscreen* (make-hash-table :test 'eq :weakness :key :synchronized t))

(defun covers-output-p (w)
  (let ((out (or (window-output w) (first (outputs)))))
    (and out
         (>= (window-width w) (output-width out))
         (>= (window-height w) (output-height out)))))

(add-hook *place-window-hook*
          (lambda (w)
            (focus-when-real w)
            (when (and (window-floating-p w) (zerop (window-x w)) (zerop (window-y w))
                       (plusp (window-width w)) (plusp (window-height w)))
              (if (and (covers-output-p w) (not (gethash w *opened-fullscreen*)))
                  (progn (setf (gethash w *opened-fullscreen*) t) (window-fullscreen w) nil)
                  (multiple-value-bind (x y width height) (opening-place w)
                    (placed w :x x :y y :width width :height height :stack :top))))))

(defun window-zoom (w)
  (when w
    (if (window-maximized-p w) (window-unmaximize w) (window-maximize w))))

(defparameter +double-click+ 2/5)

(defvar *title-pressed* nil)

(defun title-pressed (w)
  (let ((now (/ (get-internal-real-time) internal-time-units-per-second))
        (was *title-pressed*))
    (setf *title-pressed* (cons w now))
    (window-focus w)
    (if (and was (eq (car was) w) (< (- now (cdr was)) +double-click+))
        (progn (setf *title-pressed* nil) (window-zoom w))
        (window-move w))))

(defstyles chrome ()
  (".title" :background-image (gradient :title-top :title-bottom)
            :border-radius "7px 7px 0 0"
            :border-bottom (format nil "1px solid ~a" (color :title-rule))
            :min-height "26px")
  (".title.idle" :background-image (gradient :idle-top :idle-bottom))
  (".title-text" :font-family "Nunito" :font-weight "bold" :font-size (px 12)
                 :color (color :ink))
  (".title.idle .title-text" :color (color :idle-ink))
  (".lights" :margin "0 0 0 5px")
  (".light" :min-width "22px" :min-height "26px")
  (".dot" :min-width "11px" :min-height "11px" :border-radius "100%")
  (".light-mark" :min-width "11px" :min-height "11px")
  (".close .dot" :background-color (color :close))
  (".minimize .dot" :background-color (color :minimize))
  (".zoom .dot" :background-color (color :zoom))
  (".close .light-mark" :color (color :close))
  (".minimize .light-mark" :color (color :minimize))
  (".zoom .light-mark" :color (color :zoom))
  (".lights:hover .light-mark" :color (color :light-mark))
  (".title.idle .dot" :background-color (color :asleep))
  (".title.idle .light-mark" :color (color :asleep))
  (".title.idle .lights:hover .close .dot" :background-color (color :close))
  (".title.idle .lights:hover .minimize .dot" :background-color (color :minimize))
  (".title.idle .lights:hover .zoom .dot" :background-color (color :zoom))
  (".title.idle .lights:hover .light-mark" :color (color :light-mark))
  (".close:active .dot" :background-color (color :close-down))
  (".minimize:active .dot" :background-color (color :minimize-down))
  (".zoom:active .dot" :background-color (color :zoom-down))
  (".title.idle .lights:hover .close:active .dot" :background-color (color :close-down))
  (".title.idle .lights:hover .minimize:active .dot" :background-color (color :minimize-down))
  (".title.idle .lights:hover .zoom:active .dot" :background-color (color :zoom-down))
  (".depth" :margin "40px 40px 40px 40px" :border-radius "7px"
            :box-shadow +active-depth+)
  (".depth.idle" :box-shadow +inactive-depth+)
  (".grip" :min-width "6px" :min-height "6px"))

(defun light-mark (kind)
  (namestring (harbor-file
               (format nil "assets/lights/~a-symbolic.svg" kind))))

(defun light (kind does)
  (button :class (list "light" kind) :on-click does :on-release t
          (stack (gap :class "dot" :expand 0)
                 (image (light-mark kind) :class "light-mark"))))

(defdecoration title (w :side :above :when (decorated-p w)
                        :y (- +title-height+) :height +title-height+
                        :insets (26 0 0 0))
  (stack :class (list "title" (unless (front-p w) "idle"))
         (button :class "title-grab" :on-click (lambda () (title-pressed w))
                 (center (label (let ((title (window-title w)))
                                  (if (plusp (length title)) title (app-name (window-app-id w))))
                                :class "title-text")))
         (row :align :center
              (row :class "lights" :align :center :spacing 0
                   (light "close" (lambda () (window-close w)))
                   (light "minimize" (lambda () (minimize w)))
                   (light "zoom" (lambda () (window-zoom w))))
              (gap))))

(defdecoration depth (w :side :below :when (decorated-p w) :passive t
                        :x (- +shadow-room+) :y (- (+ +shadow-room+ +title-height+))
                        :width (+ (window-width w) (* 2 +shadow-room+))
                        :height (+ (window-height w) +title-height+ (* 2 +shadow-room+)))
  (gap :class (list "depth" (unless (front-p w) "idle"))))

(defparameter +grip+ 8)


(defun grip-cursor (edges)
  (let ((up (member :top edges)) (down (member :bottom edges))
        (left (member :left edges)) (right (member :right edges)))
    (cond ((or (and up left) (and down right)) "nwse-resize")
          ((or (and up right) (and down left)) "nesw-resize")
          ((or up down) "ns-resize")
          (t "ew-resize"))))

(defun grip-class (edges)
  (format nil "grip-~(~{~a~^-~}~)" edges))

(dolist (edges '((:top :left) (:top) (:top :right) (:left) (:right)
                 (:bottom :left) (:bottom) (:bottom :right)))
  (style (format nil ".~a" (grip-class edges)) :cursor (grip-cursor edges)))

(defun grip (w edges &rest props)
  (apply #'button :class (list "grip" (grip-class edges))
         :on-click (lambda () (window-resize w edges)) props))

(defun resizable-p (w)
  (not (or (window-maximized-p w) (window-fullscreen-p w))))

(defun title-room (w) (if (decorated-p w) +title-height+ 0))

(defdecoration edges (w :side :below :when (resizable-p w) :ring +grip+ :still t
                        :x (- +grip+) :y (- (+ +grip+ (title-room w)))
                        :width (+ (window-width w) (* 2 +grip+))
                        :height (+ (window-height w) (title-room w) (* 2 +grip+)))
  (column :spacing 0 :align :stretch
          (row :spacing 0 (grip w '(:top :left)) (grip w '(:top) :expand 1) (grip w '(:top :right)))
          (row :spacing 0 :expand 1 :align :stretch
               (grip w '(:left)) (gap) (grip w '(:right)))
          (row :spacing 0 (grip w '(:bottom :left)) (grip w '(:bottom) :expand 1) (grip w '(:bottom :right)))))

(setf *first-click-policy* :activate)

(defparameter +snap-reach+ 6)

(defun snap-area (w)
  (let* ((out (or (window-output w) (first (outputs))))
         (a (if out (output-area out) (area :width 1920 :height 1080)))
         (top (+ (area-y a) +menu-height+ (title-room w)))
         (bottom (- (+ (area-y a) (area-height a)) +dock-room+)))
    (values (area-x a) top (area-width a) (max 1 (- bottom top)) a)))

(add-hook *drop-window-hook*
          (lambda (w x y)
            (multiple-value-bind (left top width height a) (snap-area w)
              (let ((right (+ (area-x a) (area-width a))))
                (cond ((<= y (+ (area-y a) +menu-height+ +snap-reach+))
                       (window-maximize w))
                      ((<= x (+ (area-x a) +snap-reach+))
                       (setf (window-x w) left (window-y w) top
                             (window-width w) (floor width 2) (window-height w) height))
                      ((>= x (- right +snap-reach+))
                       (setf (window-x w) (+ left (ceiling width 2)) (window-y w) top
                             (window-width w) (floor width 2) (window-height w) height)))))))
