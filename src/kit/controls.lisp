(in-package #:harbor/kit)

(defun mark (name &rest props)
  (apply #'ui:image (namestring (ui:harbor-file (format nil "assets/kit/~a-symbolic.svg" name)))
         props))

(defun %choices (choices)
  (mapcar (lambda (c)
            (if (consp (cdr c))
                (destructuring-bind (label value &key disabled) c
                  (list label value disabled))
                (list (car c) (cdr c) nil)))
          choices))

(defun %hug (part) (ui:row part (ui:gap :expand 1)))

(defun heading (text) (ui:label text :class "kit-heading"))

(defun caption (text) (ui:label text :class "kit-note"))

(defun section (title &rest parts)
  (apply #'ui:column :spacing 8 :align :stretch
         (ui:label title :class "kit-section")
         parts))

(defun labelled (text part)
  (ui:row :spacing 12 :align :center
          (ui:label text :class "kit-label" :min-width 140)
          part))

(defun toolbar (&rest parts)
  (apply #'ui:row :class "kit-toolbar" :align :center :spacing 8 parts))

(defun footer (&rest parts)
  (apply #'ui:row :class "kit-footer" :align :center :spacing 8 parts))

(defun sidebar (&rest parts)
  (apply #'ui:column :class "kit-sidebar" :align :stretch :spacing 2 parts))

(defun attention (text)
  (ui:row :class "kit-attention" :spacing 8 :align :center
          (mark "attention" :class "kit-attention-mark")
          (ui:label text :class "kit-label")))

(defun success (text)
  (ui:row (ui:row :class "kit-success" (ui:label text :class "kit-label")) (ui:gap :expand 1)))

(defun command (text does &key kind disabled (key (format nil "command:~a" text)))
  (let ((focused (%focusable key :activate (unless disabled (g:as-handler does)))))
    (ui:button :class (list "kit-command" (and kind (string-downcase kind))
                            (and disabled "off") (and focused "kit-focused"))
               :hint key
               :on-click (unless disabled (%clicking key does))
               (ui:center (ui:label text :class "kit-command-text")))))

(defun checkbox (text subject &key disabled (key (format nil "check:~a" text)))
  (let* ((on (and (g:value subject) t))
         (toggle (lambda () (setf (g:value subject) (not (g:value subject)))))
         (focused (%focusable key :activate (unless disabled toggle))))
    (%hug
     (ui:button :class (list "kit-choice" (and disabled "off") (and focused "kit-focused"))
               :hint key
               :on-click (unless disabled (%clicking key toggle))
               (ui:row :spacing 8 :align :center
                       (ui:stack (ui:stack :class (list "kit-box" (and on "on") (and disabled "off")))
                                 (and on (ui:center (mark "check" :class "kit-tick"))))
                       (ui:label text :class "kit-label"))))))

(defun %choose-step (subject choices by)
  (let* ((open (remove-if #'third choices))
         (at (or (position (g:value subject) open :key #'second :test #'equal) -1))
         (next (nth (mod (+ at by) (max 1 (length open))) open)))
    (when next (setf (g:value subject) (second next)))
    next))

(defun radios (subject choices &key (key (format nil "radios:~a" subject)))
  (let ((choices (%choices choices)))
    (apply #'ui:column :spacing 4 :align :stretch
           (loop :for (label value disabled) :in choices
                 :collect
                 (let* ((value value)
                        (label label)
                        (mine (format nil "~a:~a" key label))
                        (on (equal value (g:value subject)))
                        (app *app*)
                        (pick (lambda () (setf (g:value subject) value)))
                        (focused (%focusable
                                  mine
                                  :activate (unless disabled pick)
                                  :keys (lambda (chord)
                                          (let ((by (cond ((member chord '("Up" "Left") :test #'string=) -1)
                                                          ((member chord '("Down" "Right") :test #'string=) 1))))
                                            (when by
                                              (let ((next (%choose-step subject choices by)))
                                                (when next (%focus app (format nil "~a:~a" key (first next)))))
                                              t))))))
                   (%hug
                    (ui:button :class (list "kit-choice" (and disabled "off") (and focused "kit-focused"))
                              :hint mine
                              :on-click (unless disabled (%clicking mine pick))
                              (ui:row :spacing 8 :align :center
                                      (ui:stack :class (list "kit-dot" (and on "on")))
                                      (ui:label label :class "kit-label")
                                      (and disabled (caption disabled))))))))))

(defun segmented (subject choices &key (key (format nil "segments:~a" subject)))
  (let* ((choices (%choices choices))
         (focused (%focusable key
                              :keys (lambda (chord)
                                      (let ((by (cond ((string= chord "Left") -1)
                                                      ((string= chord "Right") 1))))
                                        (when by (%choose-step subject choices by) t))))))
    (%hug
     (apply #'ui:row :class (list "kit-segments" (and focused "kit-focused")) :spacing 0
           :hint key
           (loop :for (label value disabled) :in choices
                 :collect (let ((value value))
                            (ui:button :class (list "kit-segment"
                                                    (and (equal value (g:value subject)) "on"))
                                       :on-click (unless disabled
                                                   (%clicking key (lambda () (setf (g:value subject) value))))
                                       (ui:center (ui:label label :class "kit-label")))))))))

(defun %editing (line chord submit)
  (flet ((did (does) (funcall does line) t))
    (cond ((string= chord "RET") (when submit (funcall (g:as-handler submit)) t))
          ((member chord '("DEL") :test #'string=) (did #'read:line-delete-backward))
          ((member chord '("Delete" "C-d") :test #'string=) (did #'read:line-delete-forward))
          ((member chord '("Left" "C-b") :test #'string=) (did #'read:line-backward))
          ((member chord '("Right" "C-f") :test #'string=) (did #'read:line-forward))
          ((member chord '("Home" "C-a") :test #'string=) (did #'read:line-beginning))
          ((member chord '("End" "C-e") :test #'string=) (did #'read:line-end))
          ((string= chord "C-k") (did #'read:line-kill-line))
          ((string= chord "C-u") (did #'read:line-clear))
          ((string= chord "C-w") (did #'read:line-kill-word))
          ((string= chord "space") (read:line-insert line " ") t)
          (t (let ((text (mode:self-inserting chord)))
               (when text (read:line-insert line text) t))))))

(defun field (subject &key placeholder invalid submit (key (format nil "field:~a" subject)))
  (let* ((line (%line key subject))
         (text (read:line-text line))
         (at (read:line-point line))
         (focused (%focusable key :keys (lambda (chord) (%editing line chord submit))))
         (shown (cond (focused (ui:row :align :center
                                       (ui:label (subseq text 0 at))
                                       (ui:stack :class "kit-caret")
                                       (ui:label (subseq text at))))
                      ((and (zerop (length text)) placeholder)
                       (ui:label placeholder :class "kit-field-hint"))
                      (t (ui:label text)))))
    (ui:column :spacing 4 :align :stretch
               (ui:button :class (list "kit-field" (and invalid "invalid") (and focused "kit-focused"))
                          :hint key
                          :on-click (%clicking key nil)
                          shown)
               (and invalid (ui:label invalid :class "kit-invalid")))))

(defun range (subject &key (low 0) (high 100) (step 5) disabled (key (format nil "range:~a" subject)))
  (let* ((focused (%focusable key
                              :keys (lambda (chord)
                                      (unless disabled
                                        (flet ((put (v) (setf (g:value subject) (max low (min high v))) t))
                                          (let ((now (or (g:value subject) low)))
                                            (cond ((member chord '("Left" "Down") :test #'string=) (put (- now step)))
                                                  ((member chord '("Right" "Up") :test #'string=) (put (+ now step)))
                                                  ((string= chord "Home") (put low))
                                                  ((string= chord "End") (put high))))))))))
    (ui:row :class (and focused "kit-focused") :hint key
            (if disabled
                (ui:slider :value (or (g:value subject) low) :low low :high high
                           :class "kit-range off" :expand 1)
                (ui:slider subject :low low :high high :class "kit-range" :expand 1)))))

(defun list-rows (items selected &key (text #'princ-to-string) on-choose
                                      (key (format nil "rows:~a" selected)))
  (let* ((all (let ((v (g:value items))) (if (listp v) v (list v))))
         (chosen (g:value selected))
         (pick (lambda (item) (setf (g:value selected) item)))
         (focused (%focusable key
                              :activate (and on-choose
                                             (lambda () (funcall on-choose (g:value selected))))
                              :keys (lambda (chord)
                                      (let* ((at (or (position (g:value selected) all :test #'equal) -1))
                                             (to (cond ((string= chord "Up") (max 0 (1- at)))
                                                       ((string= chord "Down") (min (1- (length all)) (1+ at)))
                                                       ((string= chord "Home") 0)
                                                       ((string= chord "End") (1- (length all))))))
                                        (when (and to (>= to 0) all)
                                          (funcall pick (nth to all))
                                          t))))))
    (apply #'ui:column :class (list "kit-rows" (and focused "kit-focused")) :align :stretch
           :hint key
           (loop :for item :in all
                 :collect (let ((item item))
                            (ui:button :class (list "kit-row" (and (equal item chosen) "on"))
                                       :on-click (%clicking key (lambda () (funcall pick item)))
                                       (ui:label (funcall text item) :class "kit-label")))))))
