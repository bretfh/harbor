(in-package #:harbor/test)

(def-suite wm :in all)
(in-suite wm)

(test the-layout-in-force-is-a-place-a-chord-can-write
  (let ((was (layout)))
    (setf (layout) (wide :gaps 2))
    (is (typep (layout) 'wide))
    (is (= 2 (layout-gaps (layout))))
    (setf (layout) was)))

(defun a-manager (&rest windows)
  (let ((w (make-instance 'wm::wm)))
    (dolist (each windows w)
      (push each (wm::windows-of w))
      (push each (wm::stacking-of w)))))

(defun a-window (id &rest slots)
  (let ((it (make-instance 'wm::window :of nil :id id)))
    (loop :for (name value) :on slots :by #'cddr
          :do (setf (slot-value it name) value))
    it))

(test the-hook-added-last-runs-first
  (let ((ran nil) (hook nil))
    (wm:add-hook hook (lambda (x) (push (list :one x) ran)))
    (wm:add-hook hook (lambda (x) (push (list :two x) ran)))
    (wm:run-hook hook :window)
    (is (= 2 (length ran)))
    (is (equal '(:two :window) (first (last ran))))
    (is (equal '(:one :window) (first ran)))))

(test a-hook-that-answers-stops-the-rest
  (let ((hook nil) (ran 0))
    (wm:add-hook hook (lambda (x) (declare (ignore x)) (incf ran) nil))
    (wm:add-hook hook (lambda (x) (declare (ignore x)) (incf ran) :mine))
    (is (eq :mine (wm::run-hook-until hook :window)))
    (is (= 1 ran))))

(test a-hook-that-throws-does-not-stop-the-others
  (let ((hook nil) (ran nil) (g:*to* nil))
    (wm:add-hook hook (lambda (x) (declare (ignore x)) (push :after ran)))
    (wm:add-hook hook (lambda (x) (declare (ignore x)) (error "no")))
    (wm:run-hook hook :window)
    (is (equal '(:after) ran))))

(test a-floating-window-is-placed-where-it-says-it-is
  (let* ((it (a-window 1 'wm::floating t 'wm::x 120 'wm::y 420
                       'wm::width 300 'wm::height 200))
         (w (a-manager it))
         (p (first (wm::%floating w))))
    (is (eq it (placed-window p)))
    (is (equal '(120 420 300 200)
               (list (placed-x p) (placed-y p) (placed-width p) (placed-height p))))
    (is (eq :top (placed-stacking p)))))

(test a-window-the-layout-does-not-lay-out
  (let* ((tiled (a-window 1))
         (floats (a-window 2 'wm::floating t))
         (full (a-window 3 'wm::fullscreen t))
         (w (a-manager full floats tiled))
         (wm::*place-window-hook* nil))
    (is (equal (list tiled) (wm::%mine w (reverse (wm::windows-of w)))))
    (let ((wm::*place-window-hook*
            (list (lambda (each)
                    (when (eq each tiled) (placed each :x 1 :y 1))))))
      (let ((spoken (mapcar #'placed-window (wm::%placed-by-hook w))))
        (is (null (wm::%mine w (reverse (wm::windows-of w)) spoken)))
        (is (equal (list floats)
                   (mapcar #'placed-window (wm::%floating w spoken))))))))

(test a-window-is-placed-once-even-when-two-things-place-it
  (let* ((it (a-window 1 'wm::floating t 'wm::x 5 'wm::y 5))
         (w (a-manager it))
         (wm::*place-window-hook*
           (list (lambda (each) (placed each :x 200 :y 100)))))
    (let ((placements (wm::%arranged w)))
      (is (= 1 (length placements)))
      (is (= 200 (placed-x (first placements)))))))

(test a-hook-can-place-a-window-itself
  (let* ((it (a-window 1))
         (w (a-manager it))
         (wm::*place-window-hook*
           (list (lambda (each) (placed each :x 7 :y 9 :width 11 :height 13)))))
    (let ((p (first (wm::%placed-by-hook w))))
      (is (eq it (placed-window p)))
      (is (= 7 (placed-x p))))))

(defun an-output (name x y width height)
  (let ((out (make-instance 'wm::output :of nil)))
    (setf (wm::output-name out) name (wm::output-x out) x (wm::output-y out) y
          (wm::output-width out) width (wm::output-height out) height)
    out))

(test a-maximized-window-fills-the-output-it-is-on
  (let* ((it (a-window 1 'wm::maximized t 'wm::x 40 'wm::y 40
                       'wm::width 100 'wm::height 80))
         (out (an-output "one" 0 0 1280 720))
         (w (a-manager it)))
    (setf (wm::outputs-of w) (list out) (wm::window-output it) out)
    (let ((p (first (wm::%maximized w))))
      (is (eq it (placed-window p)))
      (is (equal '(0 0 1280 720)
                 (list (placed-x p) (placed-y p)
                       (placed-width p) (placed-height p)))))))

(test a-maximized-window-is-not-one-the-layout-lays-out
  (let* ((big (a-window 1 'wm::maximized t))
         (tiled (a-window 2))
         (w (a-manager tiled big)))
    (is (equal (list tiled) (wm::%mine w (reverse (wm::windows-of w)))))))

(test a-maximized-window-is-not-placed-twice
  (let* ((it (a-window 1 'wm::maximized t 'wm::floating t))
         (out (an-output "one" 0 0 800 600))
         (w (a-manager it))
         (wm::*place-window-hook* nil))
    (setf (wm::outputs-of w) (list out) (wm::window-output it) out)
    (is (= 1 (length (wm::%arranged w))))))

(test a-window-that-is-dragged-stops-being-maximized
  (let* ((it (a-window 1 'wm::maximized t 'wm::x 3 'wm::y 4
                       'wm::width 10 'wm::height 20))
         (w (a-manager it)))
    (wm::%drag w it nil :seat)
    (is (null (wm::window-maximized-p it)))
    (is (wm::window-floating-p it))
    (is (equal '(3 4 10 20) (wm::drag-from w)))))

(test a-mouse-chord-names-a-button-a-key-chord-does-not
  (is (= #x110 (wm::button-code (mode:parse-key "s-Mouse1"))))
  (is (= #x111 (wm::button-code (mode:parse-key "Mouse3"))))
  (is (= #x112 (wm::button-code (mode:parse-key "C-Mouse2"))))
  (is (null (wm::button-code (mode:parse-key "s-Left")))))

(test a-resize-drag-takes-the-corner-the-pointer-is-in
  (let* ((it (a-window 1 'wm::x 100 'wm::y 100 'wm::width 200 'wm::height 200))
         (w (a-manager it)))
    (setf (wm::pointer-at w) (cons 110 110))
    (is (equal '(:left :top) (wm::%corner w it)))
    (setf (wm::pointer-at w) (cons 290 290))
    (is (equal '(:right :bottom) (wm::%corner w it)))
    (setf (wm::pointer-at w) nil)
    (is (equal wm::+all-edges+ (wm::%corner w it)))))

(test a-drag-moves-by-the-total-the-compositor-gives
  (let* ((it (a-window 1 'wm::x 100 'wm::y 100 'wm::width 200 'wm::height 200))
         (w (a-manager it)))
    (wm::%drag w it nil :seat)
    (wm::%dragged w it 40 -25)
    (is (equal '(140 75) (list (wm::window-x it) (wm::window-y it))))
    (wm::%dragged w it 60 -25)
    (is (equal '(160 75) (list (wm::window-x it) (wm::window-y it))))))

(test a-resize-drag-honours-the-smallest-size-the-window-asked-for
  (let* ((it (a-window 1 'wm::x 100 'wm::y 100 'wm::width 200 'wm::height 200
                       'wm::size-hints '(:min-width 150 :min-height 120)))
         (w (a-manager it)))
    (wm::%drag w it '(:right :bottom) :seat)
    (wm::%dragged w it -500 -500)
    (is (equal '(150 120) (list (wm::window-width it) (wm::window-height it))))))

(test a-maximized-window-is-not-offered-to-the-place-hook
  (let* ((big (a-window 1 'wm::maximized t))
         (full (a-window 2 'wm::fullscreen t))
         (tiled (a-window 3))
         (w (a-manager tiled full big))
         (asked nil)
         (wm::*place-window-hook*
           (list (lambda (each) (push each asked) (placed each :x 0 :y 0)))))
    (wm::%placed-by-hook w)
    (is (equal (list tiled) asked))))

(test focusing-a-window-brings-it-to-the-front
  (let* ((a (a-window 1 'wm::floating t))
         (b (a-window 2 'wm::floating t))
         (w (a-manager a b)))
    (is (eq b (first (wm::stacking-of w))))
    (wm::%focus w a)
    (is (eq a (first (wm::stacking-of w))))
    (is (equal (list b a) (reverse (wm::stacking-of w))))))

(test a-minimized-window-is-laid-out-nowhere-and-gives-up-the-focus
  (let* ((a (a-window 1 'wm::floating t))
         (b (a-window 2 'wm::floating t))
         (w (a-manager a b)))
    (wm::%focus w b)
    (wm::%minimize w b)
    (is (window-minimized-p b))
    (is (eq a (wm::focused-of w)))
    (is (not (member b (mapcar #'placed-window (wm::%floating w)))))
    (is (= 1 (window-minimized-at b)))
    (wm::%restore w b)
    (is (not (window-minimized-p b)))
    (is (eq b (wm::focused-of w)))
    (is (eq b (first (wm::stacking-of w))))))

(test a-decoration-says-where-it-sits-from-the-window-it-is-on
  (unwind-protect
       (let* ((d (defdecoration probe (w :side :below :x -36 :y (- -36 26)
                                         :width (+ 72 (window-width w))
                                         :when (window-floating-p w))
                   (label (window-title w))))
              (floats (a-window 1 'wm::floating t 'wm::width 400 'wm::height 300))
              (tiled (a-window 2)))
         (is (eq :below (wm::decoration-side d)))
         (is (equal '(-36 -62 472 300) (wm::%where-placed floats d)))
         (is (wm::%wanted floats d))
         (is (not (wm::%wanted tiled d)))
         (setf (window-minimized-p floats) t)
         (is (not (wm::%wanted floats d))))
    (forget-decoration "probe")))
