(in-package #:harbor/test)

(def-suite ui :in all)
(in-suite ui)

(defclass counted (medium) ())

(defmethod text-size ((m counted) text font &optional bold family)
  (declare (ignore font bold family))
  (values (length text) 1))

(defun laid (tree &optional (width 40) (height 6))
  (let ((m (make-instance 'counted)))
    (ui:with-pass
      (with-faces
        (restyle tree)
        (measure tree m width height)
        (lay tree m 0 0 width height)
        tree))))

(defmacro after-laying ((tree &key (width 40) (height 6)) &body body)
  (let ((m (gensym)))
    `(let ((,m (make-instance 'counted)))
       (ui:with-pass
         (with-faces
           (restyle ,tree)
           (measure ,tree ,m ,width ,height)
           (lay ,tree ,m 0 0 ,width ,height)
           (macrolet ((measured (w) `(measure ,w ,',m 1000 1000)))
             ,@body))))))

(defun box-of (w)
  (list (top w) (left w) (bottom w) (right w)))

(test a-row-puts-its-parts-side-by-side
  (let* ((one (label "ab"))
         (two (label "cde"))
         (r (laid (row :spacing 1 one two))))
    (declare (ignore r))
    (is (equal '(0 0 1 2) (box-of one)))
    (is (equal '(0 3 1 6) (box-of two)))))

(test a-gap-takes-what-is-left-over
  (let* ((one (label "ab"))
         (two (label "cd"))
         (r (laid (row :spacing 0 one (gap) two) 20)))
    (declare (ignore r))
    (is (= 0 (left one)))
    (is (= 18 (left two)))))

(test slack-is-handed-out-without-losing-a-pixel
  (let* ((parts (list (label "") (label "") (label "")))
         (r (apply #'row :spacing 0 (mapcar (lambda (p) (setf (expand p) 1) p) parts))))
    (laid r 10)
    (is (= 10 (reduce #'+ parts :key #'width)))))

(test a-class-a-rule-names-is-what-it-dresses
  (style ".wide" :min-width "30px")
  (let ((w (label "hi" :class "wide")))
    (after-laying (w)
      (is (= 30 (measured w))))))

(test a-class-list-drops-what-is-not-there
  (style ".on" :min-width "24px")
  (let ((on  (label "x" :class (list "pill" "on")))
        (off (label "x" :class (list "pill" nil))))
    (after-laying (on) (is (= 24 (measured on))))
    (after-laying (off) (is (< (measured off) 24)))))

(test the-deeper-rule-wins
  (style ".pill" :color "#111111")
  (style ".bar .pill" :color "#222222")
  (let* ((inner (label "x" :class "pill"))
         (outer (column :class "bar" inner)))
    (after-laying (outer)
      (is (equal '(#x22 #x22 #x22) (getf (style-of inner) :color))))))

(test nothing-is-written-into-the-tree-during-a-pass
  (style ".puffy" :padding "4px")
  (let ((w (label "x" :class "puffy")))
    (after-laying (w)
      (is (null (padding w))))))

(test the-sheet-follows-the-theme-it-was-worked-out-of
  (define-theme :plain '(fg "#010203" bg "#000000") '(radius 0 font-px 10)
                '((:default :fg fg)))
  (let ((was (active)))
    (setf (active) :plain)
    (let ((w (label "x" :class "window")))
      (after-laying (w)
        (is (equal '(1 2 3) (getf (style-of w) :color)))))
    (setf (active) was)))

(test the-part-on-top-is-the-part-a-click-lands-on
  (let* ((did nil)
         (under (button :on-click (lambda () (push :under did)) (label "aa")))
         (over (button :on-click (lambda () (push :over did)) (label "aa")))
         (s (laid (stack under over) 4 2)))
    (let ((thunk (ui:clicked-at s 0 1)))
      (is (functionp thunk))
      (funcall thunk)
      (is (equal '(:over) did)))))

(test a-slider-set-by-a-click-writes-where-it-was-bound
  (let* ((v (make-cell 0))
         (w (slider v :low 0 :high 100 :track 10)))
    (laid w 80)
    (setf (value w) (ui:value-at w (+ (left w) (floor (width w) 2))))
    (funcall (on-change w) (value w))
    (is (= 50 (value v)))))

(test a-surface-is-worked-out-again-when-what-it-read-moves
  (let* ((runs 0)
         (what (make-cell "one"))
         (s (create-surface "probe" (lambda () (incf runs) (label what))
                            :top 8 :left 8)))
    (is (string= "one" (text (value (tree s)))))
    (is (= 1 runs))
    (value (tree s))
    (is (= 1 runs))
    (setf (value what) "two")
    (is (string= "two" (text (value (tree s)))))
    (is (= 2 runs))
    (forget-surface "probe")))

(test a-surface-that-spans-one-axis-reserves-the-strip-it-took
  (let ((s (create-surface "strip" (lambda () (label "x"))
                           :left 0 :top 0 :bottom 0 :width 48 :reserve t)))
    (setf (value (size s)) (list :width 48 :height 1080))
    (let ((a (value (where s))))
      (is (equal '(:top :left :bottom) (ui:anchor-edges a)))
      (is (= 48 (ui:anchor-width a)))
      (is (= 0 (ui:anchor-height a)))
      (is (= 48 (ui:anchor-reserve a))))
    (forget-surface "strip")))

(test a-surface-anchored-to-one-corner-is-as-big-as-it-measured
  (let ((s (create-surface "corner" (lambda () (label "x")) :top 8 :right 8)))
    (setf (value (size s)) (list :width 120 :height 40))
    (let ((a (value (where s))))
      (is (equal '(:top :right) (ui:anchor-edges a)))
      (is (= 120 (ui:anchor-width a)))
      (is (= 40 (ui:anchor-height a)))
      (is (= 0 (ui:anchor-reserve a)))
      (is (equal '(8 8 0 0) (ui:anchor-margin a))))
    (forget-surface "corner")))

(test a-surface-goes-up-and-down-by-name
  (let ((s (create-surface "probe-two" (lambda () (label "x")) :top 0 :left 0)))
    (is (null (visiblep s)))
    (show "probe-two")
    (is (eq t (visiblep s)))
    (toggle "probe-two")
    (is (null (visiblep "probe-two")))
    (forget-surface "probe-two")))

(test a-rule-that-sets-the-face-reaches-the-widget
  (style ".heavy" :font-weight "bold" :font-family "\"Some Face\", monospace")
  (let ((w (label "x" :class "heavy")))
    (after-laying (w)
      (is (eq t (ui:boldp w)))
      (is (string= "Some Face" (ui:family-of w)))))
  (let ((w (label "x")))
    (after-laying (w)
      (is (null (ui:boldp w)))
      (is (null (ui:family-of w))))))

(test a-face-that-is-bold-is-bold-without-a-rule
  (set-face :loud '(:fg fg :bold t :underline t))
  (let ((w (label "x" :face :loud)))
    (after-laying (w)
      (is (eq t (ui:boldp w)))
      (is (eq t (ui:underlinep w)))
      (is (null (ui:italicp w)))))
  (set-face :loud nil))

(test a-selector-that-names-nothing-says-so
  (signals error (style "bar" :padding "8px"))
  (signals error (style ".pill, wrong" :padding "8px"))
  (is (string= ".pill" (style ".pill" :padding "8px"))))

(test a-rule-written-again-drops-the-earlier-one-and-goes-last
  (style ".one" :color "#010101")
  (style ".two" :color "#020202")
  (style ".one" :color "#030303")
  (let ((w (label "x" :class "one two")))
    (after-laying (w)

      (is (equal '(3 3 3) (getf (style-of w) :color)))))
  (style ".two" :color "#040404")
  (let ((w (label "x" :class "one two")))
    (after-laying (w)
      (is (equal '(4 4 4) (getf (style-of w) :color))))))

(test glass-says-which-colour-the-theme-is-missing
  (define-theme :bare '(fg "#ffffff") '(radius 0) '((:default :fg fg)))
  (let ((was (active)))
    (setf (active) :bare)
    (signals error (glass :bg-dim))
    (setf (active) was)))

(test a-surface-that-spans-both-axes-asks-for-neither-size
  (let ((s (create-surface "paper" (lambda () (label "x"))
                           :top 0 :left 0 :right 0 :bottom 0)))
    (setf (value (size s)) (list :width 120 :height 40))
    (let ((a (value (where s))))
      (is (equal '(:top :left :bottom :right) (ui:anchor-edges a)))
      (is (= 0 (ui:anchor-width a)))
      (is (= 0 (ui:anchor-height a))))
    (forget-surface "paper")))

(test a-size-that-is-given-is-the-size
  (let ((s (create-surface "fixed" (lambda () (label "x"))
                           :left 0 :top 0 :bottom 0 :width 56 :reserve 40)))
    (setf (value (size s)) (list :width 120 :height 720))
    (let ((a (value (where s))))
      (is (= 56 (ui:anchor-width a)))
      (is (= 40 (ui:anchor-reserve a))))
    (forget-surface "fixed")))

(test a-surface-anchored-to-nothing-is-as-big-as-it-measured
  (let ((s (create-surface "loose" (lambda () (label "x")))))
    (setf (value (size s)) (list :width 90 :height 30))
    (let ((a (value (where s))))
      (is (null (ui:anchor-edges a)))
      (is (= 90 (ui:anchor-width a)))
      (is (= 30 (ui:anchor-height a)))
      (is (= 0 (ui:anchor-reserve a))))
    (forget-surface "loose")))

(defun rect-of (s &optional (output '(0 0 1280 720)))
  (multiple-value-list (ui:anchor-rect (value (where s)) output)))

(test a-strip-spans-the-axis-it-is-anchored-to-and-sits-off-the-other
  (let ((s (create-surface "r-strip" (lambda () (label "x"))
                           :left 0 :top 0 :bottom 0 :width 36 :reserve t)))
    (setf (value (size s)) (list :width 36 :height 720))
    (is (equal '(0 0 36 720) (rect-of s)))
    (forget-surface "r-strip")))

(test a-corner-sits-that-far-off-both-edges-at-what-it-measured
  (let ((s (create-surface "r-corner" (lambda () (label "x")) :top 8 :right 8)))
    (setf (value (size s)) (list :width 120 :height 40))
    (is (equal '(1152 8 120 40) (rect-of s)))
    (forget-surface "r-corner")))

(test a-surface-anchored-to-both-edges-of-both-axes-is-the-output-less-margins
  (let ((s (create-surface "r-paper" (lambda () (label "x"))
                           :top 0 :left 0 :right 0 :bottom 12)))
    (setf (value (size s)) (list :width 120 :height 40))
    (is (equal '(0 0 1280 708) (rect-of s)))
    (forget-surface "r-paper")))

(test a-surface-anchored-to-nothing-is-in-the-middle
  (let ((s (create-surface "r-loose" (lambda () (label "x")))))
    (setf (value (size s)) (list :width 90 :height 30))
    (is (equal '(595 345 90 30) (rect-of s)))
    (forget-surface "r-loose")))

(test a-rect-is-worked-out-against-the-output-it-is-on
  (let ((s (create-surface "r-second" (lambda () (label "x")) :top 8 :left 8)))
    (setf (value (size s)) (list :width 100 :height 20))
    (is (equal '(1288 8 100 20) (rect-of s '(1280 0 1280 720))))
    (forget-surface "r-second")))

(test a-surface-says-which-output-it-is-on
  (let ((s (create-surface "r-named" (lambda () (label "x"))
                           :top 0 :left 0 :output "HEADLESS-2")))
    (is (equal "HEADLESS-2" (ui:anchor-output (value (where s)))))
    (forget-surface "r-named")))

(test what-asks-before-it-does-it-puts-a-surface-up-and-runs-on-yes
  (let* ((did nil)
         (w (button :on-click (lambda () (setf did t)) :confirm "Really?"
                    (label "go"))))
    (funcall (on-click w))
    (let ((s (surface "confirm")))
      (is (not (null s)))
      (is (visiblep s))
      (is (null did))

      (let ((tree (value (tree s))))
        (is (search "Really?" (text (first (parts tree))))))
      (funcall (on-click (second (parts (second (parts (value (tree s))))))))
      (is (eq t did))
      (is (null (visiblep s))))
    (forget-surface "confirm")))


(test a-shadow-is-every-layer-it-names
  (let ((layers (funcall (cdr (assoc :box-shadow ui::*properties*))
                         (list :box-shadow "0 0 2px 1px #14243a66, 0 3px 7px #10223a4d, 0 18px 36px #10223a5c"))))
    (is (= 3 (length layers)))
    (is (equal '(0 0 2 1) (list (getf (first layers) :x) (getf (first layers) :y)
                                (getf (first layers) :blur) (getf (first layers) :spread))))
    (is (< (abs (- (fourth (getf (first layers) :color)) (/ #x66 255.0))) 0.001))
    (is (= 18 (getf (third layers) :y)))))

(test a-gradient-runs-down-unless-told-across
  (flet ((parse (v) (funcall (cdr (assoc :background-image ui::*properties*))
                             (list :background-image v))))
    (let ((down (parse "linear-gradient(#dedede, #c4c4c4)"))
          (across (parse "linear-gradient(to right, #dedede, #c4c4c4, #000000)")))
      (is (null (getf down :across)))
      (is (= 2 (length (getf down :stops))))
      (is (getf across :across))
      (is (= 3 (length (getf across :stops)))))))

(test corners-can-differ-and-an-edge-can-have-its-own-line
  (let ((radius (cdr (assoc :border-radius ui::*properties*)))
        (bottom (cdr (assoc :border-bottom ui::*properties*))))
    (is (equal '(7 7 0 0) (funcall radius (list :border-radius "7px 7px 0 0"))))
    (is (= 7 (funcall radius (list :border-radius "7px"))))
    (is (= 1 (first (funcall bottom (list :border-bottom "1px solid #ababab")))))))

(test the-pointer-over-a-widget-is-what-hover-dresses
  (style ".lit" :color "#101010")
  (style ".lit:hover" :color "#202020")
  (let* ((a (label "aa" :class "lit"))
         (b (label "bb" :class "lit"))
         (r (row :spacing 0 a b)))
    (after-laying (r)
      (is (member b (ui:hover r 0 3)))
      (is (not (member a (ui:hovering r 0 3))))
      (restyle r)
      (is (equal '(#x20 #x20 #x20) (getf (style-of b) :color)))
      (is (equal '(#x10 #x10 #x10) (getf (style-of a) :color)))
      (ui:hover r nil nil)
      (restyle r)
      (is (equal '(#x10 #x10 #x10) (getf (style-of b) :color))))))

(test a-rule-names-the-cursor-the-css-way
  (let ((cursor (cdr (assoc :cursor ui::*properties*))))
    (is (eq :nwse-resize (funcall cursor (list :cursor "nwse-resize"))))
    (is (null (funcall cursor (list :cursor ""))))))
