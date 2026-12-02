(in-package #:harbor/kit)

(defun %label-of (choices value)
  (or (first (find value choices :key #'second :test #'equal)) ""))

(defun dropdown (subject choices &key (key (format nil "dropdown:~a" subject)))
  (let* ((choices (%choices choices))
         (app *app*)
         (opens (lambda ()
                  (setf (g:value (popover-cell app))
                        (list :key key :subject subject :choices choices
                              :at (or (position (g:value subject) choices :key #'second
                                                                           :test #'equal)
                                      (position nil choices :key #'third))))))
         (focused (%focusable key
                              :activate opens
                              :keys (lambda (chord)
                                      (when (member chord '("Down" "Up") :test #'string=)
                                        (funcall opens)
                                        t)))))
    (ui:button :class (list "kit-dropdown" (and focused "kit-focused"))
               :hint key
               :on-click (%clicking key opens)
               (ui:row :spacing 8 :align :center
                       (ui:label (%label-of choices (g:value subject)) :class "kit-label")
                       (ui:gap :expand 1)
                       (mark "chevron" :class "kit-chevron")))))

(defun %close-popover (app)
  (setf (g:value (popover-cell app)) nil)
  t)

(defun %commit (app index)
  (let* ((it (g:value (popover-cell app)))
         (choice (and it index (nth index (getf it :choices)))))
    (when (and choice (not (third choice)))
      (setf (g:value (getf it :subject)) (second choice)))
    (%close-popover app)))

(defun %candidate (app by &key from)
  (let* ((it (g:value (popover-cell app)))
         (choices (getf it :choices))
         (n (length choices))
         (at (or from (getf it :at) -1)))
    (loop :repeat n
          :do (setf at (mod (+ at by) n))
          :unless (third (nth at choices))
            :return (setf (g:value (popover-cell app))
                          (list* :at at (loop :for (k v) :on it :by #'cddr
                                              :unless (eq k :at) :append (list k v)))))
    t))

(defun %prefixed (choices text)
  (position-if (lambda (c)
                 (let ((label (first c)))
                   (and (not (third c))
                        (>= (length label) (length text))
                        (string-equal text label :end2 (length text)))))
               choices))

(defun %popover-key (app chord)
  (let ((it (g:value (popover-cell app))))
    (cond ((string= chord "Down") (%candidate app 1))
          ((string= chord "Up") (%candidate app -1))
          ((string= chord "Home") (%candidate app 1 :from -1))
          ((string= chord "End") (%candidate app -1 :from 0))
          ((member chord '("RET" "space") :test #'string=) (%commit app (getf it :at)))
          ((string= chord "Escape") (%close-popover app))
          ((string= chord "TAB") (%close-popover app) (focus-next app))
          (t (let* ((text (mode:self-inserting chord))
                    (at (and text (%prefixed (getf it :choices) text))))
               (when at (%candidate app 1 :from (1- at)))
               (and text t))))))

(defun %popover-tree (it)
  (let* ((app *app*)
         (committed (g:value (getf it :subject))))
    (ui:anchored
     (apply #'ui:column :class "kit-popover" :align :stretch
            (loop :for (label value disabled) :in (getf it :choices)
                  :for i :from 0
                  :collect (let ((i i))
                             (ui:button :class (list "kit-option" (and (eql i (getf it :at)) "on")
                                                     (and disabled "off"))
                                        :on-click (unless disabled (lambda () (%commit app i)))
                                        (ui:row :spacing 6 :align :center
                                                (if (equal value committed)
                                                    (mark "check" :class "kit-option-check")
                                                    (ui:stack :min-width 11))
                                                (ui:label label :class "kit-label")
                                                (and disabled (caption disabled)))))))
     (getf it :key)
     :match t)))

(defclass sheet ()
  ((question :initarg :question :reader question)
   (detail   :initarg :detail   :reader detail)
   (commands :initarg :commands :reader commands)
   (body     :initarg :body     :reader body)))

(defun %answer (app thunk)
  (setf (g:value (sheet-cell app)) nil)
  (when thunk (funcall (g:as-handler thunk)))
  t)

(defun %cancel-sheet (app)
  (let ((it (g:value (sheet-cell app))))
    (when it (%answer app (second (first (commands it)))))))

(defun %sheet-tree (it)
  (let ((app *app*))
    (ui:column :align :center
               (ui:column :class "kit-sheet" :spacing 14 :align :stretch
                          (ui:label (question it) :class "kit-sheet-question")
                          (and (detail it) (ui:label (detail it) :class "kit-label"))
                          (and (body it) (funcall (body it)))
                          (apply #'ui:row :spacing 8
                                 (ui:gap :expand 1)
                                 (loop :for (text thunk kind) :in (commands it)
                                       :collect (let ((thunk thunk))
                                                  (command text (lambda () (%answer app thunk))
                                                           :kind kind
                                                           :key (format nil "sheet:~a" text))))))
               (ui:gap :expand 1))))

(defun ask (question &key detail body (commands '(("Cancel" nil) ("OK" nil :primary)))
                          (app *active-app*))
  (let ((app (if (typep app 'app) app (app-named app))))
    (when app
      (setf (g:value (sheet-cell app))
            (make-instance 'sheet :question question :detail detail
                                  :commands commands :body body))
      (%focus app (format nil "sheet:~a" (first (first commands)))))
    app))

(defun sheet-open-p (&optional (app *active-app*))
  (let ((app (if (typep app 'app) app (app-named app))))
    (and app (g:value (sheet-cell app)) t)))

(defun close-sheet (&optional (app *active-app*))
  (let ((app (if (typep app 'app) app (app-named app))))
    (when app (%cancel-sheet app))))
