(in-package #:sill/test)

(def-suite ui :in all)
(in-suite ui)

(defclass counted (ui:medium) ())

(defmethod ui:text-size ((m counted) text font)
  (declare (ignore font))
  (values (length text) 1))

(defun laid (tree &optional (width 40) (height 6))
  (let ((m (make-instance 'counted)))
    (ui:with-pass
      (ui:with-faces
        (ui:dress tree)
        (ui:measure tree m width height)
        (ui:lay tree m 0 0 width height)
        tree))))

(defmacro after-laying ((tree &key (width 40) (height 6)) &body body)
  (let ((m (gensym)))
    `(let ((,m (make-instance 'counted)))
       (ui:with-pass
         (ui:with-faces
           (ui:dress ,tree)
           (ui:measure ,tree ,m ,width ,height)
           (ui:lay ,tree ,m 0 0 ,width ,height)
           (macrolet ((measured (w) `(ui:measure ,w ,',m 1000 1000)))
             ,@body))))))

(defun box-of (w)
  (list (ui:top w) (ui:left w) (ui:bottom w) (ui:right w)))

(test a-row-puts-its-parts-side-by-side
  (let* ((one (ui:label "ab"))
         (two (ui:label "cde"))
         (r (laid (ui:row :spacing 1 one two))))
    (declare (ignore r))
    (is (equal '(0 0 1 2) (box-of one)))
    (is (equal '(0 3 1 6) (box-of two)))))

(test a-gap-takes-what-is-left-over
  (let* ((one (ui:label "ab"))
         (two (ui:label "cd"))
         (r (laid (ui:row :spacing 0 one (ui:gap) two) 20)))
    (declare (ignore r))
    (is (= 0 (ui:left one)))
    (is (= 18 (ui:left two)))))

(test slack-is-handed-out-without-losing-a-pixel
  (let* ((parts (list (ui:label "") (ui:label "") (ui:label "")))
         (r (apply #'ui:row :spacing 0 (mapcar (lambda (p) (setf (ui:expand p) 1) p) parts))))
    (laid r 10)
    (is (= 10 (reduce #'+ parts :key #'ui:width)))))

(test a-class-a-rule-names-is-what-it-dresses
  (ui:style ".wide" (list :min-width "30px"))
  (let ((w (ui:label "hi" :class "wide")))
    (after-laying (w)
      (is (= 30 (measured w))))))

(test the-deeper-rule-wins
  (ui:style ".pill" (list :color "#111111"))
  (ui:style ".bar .pill" (list :color "#222222"))
  (let* ((inner (ui:label "x" :class "pill"))
         (outer (ui:column :class "bar" inner)))
    (after-laying (outer)
      (is (equal '(#x22 #x22 #x22) (getf (ui:styled inner) :fg))))))

(test nothing-is-written-into-the-tree-during-a-pass
  (ui:style ".puffy" (list :padding "4px"))
  (let ((w (ui:label "x" :class "puffy")))
    (after-laying (w)
      (is (null (ui:pad w))))))

(test the-sheet-follows-the-theme-it-was-worked-out-of
  (ui:build :plain '(fg "#010203" bg "#000000") '(radius 0 font-px 10) '((:default :fg fg)))
  (let ((was (ui:active)))
    (setf (ui:active) :plain)
    (let ((w (ui:label "x" :class "window")))
      (after-laying (w)
        (is (equal '(1 2 3) (getf (ui:styled w) :fg)))))
    (setf (ui:active) was)))

(test the-part-on-top-is-the-part-a-click-lands-on
  (let* ((said nil)
         (under (ui:button :on-click (lambda () (push :under said)) (ui:label "aa")))
         (over (ui:button :on-click (lambda () (push :over said)) (ui:label "aa")))
         (s (laid (ui:stack under over) 4 2)))
    (let ((thunk (ui:clicked-at s 0 1)))
      (is (functionp thunk))
      (funcall thunk)
      (is (equal '(:over) said)))))

(test a-slider-set-by-a-click-writes-where-it-was-bound
  (let* ((v (g:value 0))
         (w (ui:slider v :low 0 :high 100 :track 10)))
    (laid w 80)
    (setf (ui:held w) (ui:value-at w (+ (ui:left w) (floor (ui:width w) 2))))
    (funcall (ui:on-change w) (ui:held w))
    (is (= 50 (g:held v)))))

(test a-surface-is-worked-out-again-when-what-it-read-moves
  (let* ((runs 0)
         (what (g:value "one"))
         (s (ui:make-surface "probe" (lambda () (incf runs) (ui:label what)) :as 'ui:panel)))
    (is (string= "one" (ui:content (g:held (ui:tree s)))))
    (is (= 1 runs))
    (g:held (ui:tree s))
    (is (= 1 runs))
    (setf (g:held what) "two")
    (is (string= "two" (ui:content (g:held (ui:tree s)))))
    (is (= 2 runs))
    (ui:forget-surface "probe")))

(test a-bar-reserves-the-strip-it-took
  (let ((s (ui:make-surface "strip" (lambda () (ui:label "x")) :as 'ui:bar)))
    (setf (g:held (ui:size s)) (list :width 48 :height 1080))
    (let ((where (g:held (ui:where s))))
      (is (equal '(:top :left :bottom) (ui:edges-of where)))
      (is (= 48 (ui:reserve-of where))))
    (ui:forget-surface "strip")))
