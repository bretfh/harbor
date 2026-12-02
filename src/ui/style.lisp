(in-package #:harbor/ui)

(declaim (ftype function rules))

(defvar *properties* nil)

(defun property (key parser)
  (setf *properties*
        (append (remove key *properties* :key #'car) (list (cons key parser))))
  key)

(defun properties ()
  (sort (mapcar #'car *properties*) #'string< :key #'symbol-name))

(defun %words (s)
  (remove "" (uiop:split-string s :separator '(#\space #\tab)) :test #'string=))

(defun %segment (s)
  (cond ((string= s "*") (list :any t :classes nil :pseudo nil))
        ((find #\. s)
         (let* ((colon (position #\: s))
                (pseudo (and colon (subseq s (1+ colon))))
                (body (subseq s 0 (or colon (length s)))))
           (list :any nil
                 :classes (remove "" (uiop:split-string body :separator ".")
                                  :test #'string=)
                 :pseudo pseudo)))
        (t nil)))

(defun segments (s)
  (let ((segments (mapcar #'%segment (%words s))))
    (when (member nil segments)
      (error "~s is not a selector harbor can match: a class starts with a dot." s))
    segments))

(defun %group (text)
  (mapcar (lambda (g) (segments (string-trim " " g)))
          (uiop:split-string text :separator '(#\,))))

(defun %readable (text) (%group text) text)

(defun specificity (segments)
  (list (length segments)
        (reduce #'+ segments :key (lambda (s) (length (getf s :classes)))
                             :initial-value 0)))

(defun %beats (a b)
  (destructuring-bind (as ac) a
    (destructuring-bind (bs bc) b
      (or (> as bs) (and (= as bs) (> ac bc))))))

(defun %compiled (cascade)
  (loop :for (text props) :in cascade
        :for at :from 0
        :append (loop :for segments :in (%group text)
                      :collect (list segments props (specificity segments) at))))

(defun %states (entry)
  (loop :for tail :on entry
        :while (keywordp (car tail))
        :collect (car tail) :into states
        :finally (return (values states tail))))

(defun %fits (segment entry hover)
  (multiple-value-bind (states classes) (%states entry)
    (let ((hover (or hover (member :hover states)))
          (pseudo (getf segment :pseudo)))
      (and (or (null pseudo)
               (and (string= pseudo "hover") hover)
               (and (string= pseudo "active") (member :active states)))
           (or (getf segment :any)
               (subsetp (getf segment :classes) classes :test #'string=))))))

(defun %above (segments chain)
  (if (null segments)
      t
      (loop :for tail :on chain
            :when (%fits (first segments) (first tail) nil)
              :do (return (%above (rest segments) (rest tail)))
            :finally (return nil))))

(defun %matches (segments chain hover)
  (and segments chain
       (%fits (car (last segments)) (car (last chain)) hover)
       (%above (butlast segments) (butlast chain))))

(defun %props (chain hover)
  (let ((found (loop :for rule :in (rules)
                     :when (%matches (first rule) chain hover) :collect rule)))
    (let ((merged nil))
      (dolist (rule (stable-sort found (lambda (a b)
                                         (cond ((%beats (third a) (third b)) nil)
                                               ((%beats (third b) (third a)) t)
                                               (t (< (fourth a) (fourth b))))))
                    merged)
        (loop :for (k v) :on (second rule) :by #'cddr
              :do (setf (getf merged k) v))))))

(defun resolve (chain &key hover)
  (let ((props (%props chain hover))
        (out nil))
    (loop :for (key . parser) :in *properties*
          :for v := (funcall parser props)
          :when v :do (setf out (append out (list key v))))
    out))

(defun classes (it)
  (typecase it
    (null nil)
    (symbol (list (string-downcase (symbol-name it))))
    (string (remove "" (uiop:split-string it :separator '(#\space)) :test #'string=))
    (cons (mapcan #'classes it))))

(defun %lengths (v)
  (typecase v
    (real (list (round v)))
    (cons (mapcar #'round v))
    (string (loop :for tok :in (%words v)
                  :for n := (and (plusp (length tok))
                                 (digit-char-p (char tok 0))
                                 (not (search "rem" tok)) (not (find #\% tok))
                                 (parse-integer tok :junk-allowed t))
                  :when n :collect n))
    (t nil)))

(defun %rgba (s n)
  (let* ((open (position #\( s)) (close (position #\) s))
         (parts (uiop:split-string (subseq s (1+ open) close) :separator '(#\,))))
    (when (>= (length parts) n)
      (flet ((num (i)
               (let ((*read-eval* nil))
                 (read-from-string (string-trim " " (nth i parts))))))
        (list (num 0) (num 1) (num 2) (if (= n 4) (float (num 3)) 1.0))))))

(defun %color (s)
  (cond ((or (null s) (equal s "transparent") (equal s "none")) nil)
        ((and (stringp s) (plusp (length s)) (char= (char s 0) #\#))
         (let ((rgb (unhex s)))
           (when rgb
             (append rgb
                     (list (if (>= (length s) 9)
                               (/ (parse-integer s :start 7 :end 9 :radix 16)
                                  255.0)
                               1.0))))))
        ((and (stringp s) (eql 0 (search "rgba(" s))) (%rgba s 4))
        ((and (stringp s) (eql 0 (search "rgb(" s)))  (%rgba s 3))
        (t nil)))

(defun %layers (s)
  (let ((depth 0) (start 0) (out nil))
    (loop :for i :from 0 :below (length s)
          :for c := (char s i)
          :do (case c
                (#\( (incf depth))
                (#\) (decf depth))
                (#\, (when (zerop depth)
                       (push (string-trim " " (subseq s start i)) out)
                       (setf start (1+ i))))))
    (push (string-trim " " (subseq s start)) out)
    (remove "" (nreverse out) :test #'string=)))

(defun %signed-lengths (s)
  (loop :for tok :in (%words s)
        :for n := (let ((at (if (and (plusp (length tok)) (char= (char tok 0) #\-)) 1 0)))
                    (and (< at (length tok))
                         (digit-char-p (char tok at))
                         (not (find #\% tok))
                         (parse-integer tok :junk-allowed t)))
        :when n :collect n))

(defun %box (v)
  (let ((l (%lengths v)))
    (case (length l)
      (0 nil)
      (1 (list (first l) (first l) (first l) (first l)))
      (2 (list (first l) (second l) (first l) (second l)))
      (3 (list (first l) (second l) (third l) (second l)))
      (t (subseq l 0 4)))))

(property :background-color (lambda (p) (%color (getf p :background-color))))
(property :color (lambda (p) (let ((c (%color (getf p :color))))
                               (and c (subseq c 0 3)))))
(property :font-weight (lambda (p) (equal (getf p :font-weight) "bold")))

(defun %family (v)
  (when (stringp v)
    (let ((first (string-trim " " (first (uiop:split-string v :separator '(#\,))))))
      (when (plusp (length first))
        (string-trim "\"'" first)))))

(property :font-family (lambda (p) (%family (getf p :font-family))))
(property :font-size (lambda (p) (first (%lengths (getf p :font-size)))))
(property :min-width (lambda (p) (first (%lengths (getf p :min-width)))))
(property :min-height (lambda (p) (first (%lengths (getf p :min-height)))))

(property :border-radius
          (lambda (p)
            (let ((v (getf p :border-radius)))
              (cond ((null v) nil)
                    ((realp v) (round v))
                    ((and (stringp v) (search "100%" v)) :round)
                    (t (let ((corners (%box v)))
                         (cond ((null corners) nil)
                               ((every (lambda (r) (= r (first corners))) corners)
                                (first corners))
                               (t corners))))))))

(property :padding
          (lambda (p)
            (let ((l (%lengths (getf p :padding))))
              (case (length l)
                (0 nil)
                (1 (cons (first l) (first l)))
                (2 (cons (second l) (first l)))
                (3 (cons (second l) (round (+ (first l) (third l)) 2)))
                (t (cons (round (+ (second l) (fourth l)) 2)
                         (round (+ (first l) (third l)) 2)))))))

(property :margin
          (lambda (p)
            (let ((m (or (%box (getf p :margin)) (list 0 0 0 0))))
              (loop :for key :in '(:margin-top :margin-right :margin-bottom
                                   :margin-left)
                    :for i :from 0
                    :for v := (first (%lengths (getf p key)))
                    :when v :do (setf (nth i m) v))
              (unless (every #'zerop m) m))))

(property :background-image
          (lambda (p)
            (let ((v (getf p :background-image)))
              (when (and v (search "linear-gradient" v))
                (let* ((open (position #\( v))
                       (close (position #\) v :from-end t))
                       (parts (%layers (subseq v (1+ open) close)))
                       (across (member (first parts) '("to right" "90deg")
                                       :test #'string=))
                       (stops (loop :for part :in parts
                                    :for c := (%color part)
                                    :when c :collect c)))
                  (when (>= (length stops) 2)
                    (list :across (and across t) :stops stops)))))))

(defun %stroke (v)
  (when (and (stringp v) (search "solid" v))
    (let ((c (%color (car (last (%words v))))))
      (and c (list (or (first (%lengths v)) 1) c)))))

(property :border
          (lambda (p)
            (or (%stroke (getf p :border))
                (when (equal (getf p :border-style) "solid")
                  (let ((c (%color (getf p :border-color))))
                    (list (or (first (%lengths (getf p :border-width))) 1)
                          (and c (subseq c 0 3))))))))

(dolist (edge '(:border-top :border-right :border-bottom :border-left))
  (let ((edge edge))
    (property edge (lambda (p) (%stroke (getf p edge))))))

(property :box-shadow-inset
          (lambda (p)
            (let ((v (getf p :box-shadow)))
              (when (and v (search "inset" v))
                (let ((c (%color (car (last (%words v))))))
                  (when c (list (subseq c 0 3)
                                (or (first (%lengths v)) 3))))))))

(property :box-shadow
          (lambda (p)
            (let ((v (getf p :box-shadow)))
              (when (and v (not (search "inset" v)) (search "px" v))
                (loop :for layer :in (%layers v)
                      :for l := (%signed-lengths layer)
                      :for c := (%color (car (last (%words layer))))
                      :when (and (>= (length l) 2) c)
                        :collect (list :x (first l) :y (second l)
                                       :blur (or (third l) 0)
                                       :spread (or (fourth l) 0)
                                       :color c))))))

(property :opacity
          (lambda (p)
            (let* ((v (getf p :opacity))
                   (n (if (realp v)
                          v
                          (and (stringp v)
                               (ignore-errors
                                (with-standard-io-syntax
                                  (let ((*read-eval* nil))
                                    (read-from-string v))))))))
              (when (realp n) (float (max 0 (min 1 n)) 1.0)))))

(property :text-align
          (lambda (p)
            (let ((v (getf p :text-align)))
              (cond ((member v '("left" "start") :test #'equal) :start)
                    ((member v '("right" "end") :test #'equal) :end)
                    ((equal v "justify") :stretch)
                    (t nil)))))

(property :thumb-size (lambda (p) (first (%lengths (getf p :thumb-size)))))
(property :thumb-color (lambda (p) (%color (getf p :thumb-color))))
(property :thumb-edge (lambda (p) (%color (getf p :thumb-edge))))
(property :track-size (lambda (p) (first (%lengths (getf p :track-size)))))

(property :cursor
          (lambda (p)
            (let ((v (getf p :cursor)))
              (and (stringp v) (plusp (length v))
                   (intern (string-upcase v) :keyword)))))

(property :object-fit
          (lambda (p)
            (let ((v (getf p :object-fit)))
              (cond ((equal v "cover") :cover)
                    ((equal v "contain") :contain)
                    (t nil)))))

(defvar *rules* (g:make-cell nil))

(defun %tone (role else)
  (or (%role (theme-palette (themed (active))) role) else))

(defun glass (role &optional (a (metric :opacity 0.4)))
  (let ((rgb (or (unhex (%tone role nil))
                 (error "the active theme has no colour ~s to make glass of." role))))
    (format nil "rgba(~d, ~d, ~d, ~a)" (first rgb) (second rgb) (third rgb) a)))

(defun radius () (format nil "~apx" (metric :radius 8)))

(defun mono () (format nil "~s, monospace" (metric :font "Maple Mono NF")))

(defgeneric selector (it)
  (:method ((it string)) it)
  (:method ((it symbol)) (format nil ".~(~a~)" (symbol-name it)))
  (:method ((it cons)) (format nil "~{.~(~a~)~}" (mapcar #'symbol-name it))))

(defun styles () (value *rules*))

(defun style (selector &rest properties)
  (put-rules (list (list selector properties)))
  (selector selector))

(defun hovered (&rest selectors)
  (format nil "~{~a:hover~^, ~}" selectors))

(defun put-rules (pairs)
  (let* ((had (value *rules*))
         (now (loop :for (sel props) :in pairs
                    :collect (list (%readable (selector sel)) props)))
         (named (mapcar #'first now))
         (kept (remove-if (lambda (rule) (member (first rule) named :test #'string=))
                          had)))
    (setf (value *rules*) (append kept now))))

(defun built-in ()
  (list
   (list "*" (list :border-width "0" :border-style "none" :box-shadow "none"
                   :background-color "transparent" :background-image "none"))
   (list ".window" (list :font-family (mono)
                         :font-size (format nil "~apx" (metric :font-px 15))
                         :color (%tone :fg "#ffffff")))

   (list ".confirm" (list :background-color (%tone :bg "#000000")
                          :color (%tone :fg "#ffffff")
                          :border-width "1px" :border-style "solid"
                          :border-color (%tone :border (%tone :fg "#ffffff"))
                          :border-radius (radius)
                          :padding "18px" :min-width "260px"))
   (list ".confirm-question" (list :color (%tone :fg "#ffffff") :font-weight "bold"
                                   :padding "0 0 6px 0"))
   (list ".confirm-yes" (list :background-color (%tone :red "#aa3333")
                              :color (%tone :accent-fg (%tone :fg "#ffffff"))
                              :border-radius (radius)
                              :padding "8px 18px" :min-width "80px"))
   (list ".confirm-no" (list :background-color (%tone :bg-active (%tone :bg "#222222"))
                             :color (%tone :fg "#ffffff")
                             :border-radius (radius)
                             :padding "8px 18px" :min-width "80px"))))

(defvar *sheets* (g:make-cell nil))

(defun put-sheet (name builds)
  (setf (value *sheets*)
        (append (remove name (value *sheets*) :key #'first)
                (list (cons name builds))))
  name)

(defmacro defstyles (name () &body rules)
  `(put-sheet ',name (lambda () (list ,@(loop :for (selector . properties) :in rules
                                               :collect `(list ,selector (list ,@properties)))))))

(defun %sheeted ()
  (loop :for (nil . builds) :in (value *sheets*)
        :append (loop :for (sel props) :in (handler-case (funcall builds)
                                             (error (c) (g:note "styles: ~a" c) nil))
                      :collect (list (%readable (selector sel)) props))))

(defvar *sheet*
  (g:make-derived (lambda () (%compiled (append (built-in) (%sheeted) (styles))))))

(defun rules () (value *sheet*))

(defun sheet () *sheet*)
