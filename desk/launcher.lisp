(in-package #:harbor/user)

(defparameter +launcher-rows+ 8)

(defstyles launcher ()
  (".launcher" :background-color (color :paper) :border-radius "12px"
               :border (format nil "1px solid ~a" (color :menu-edge))
               :padding "10px" :min-width "560px" :box-shadow +popup-depth+
               :margin "0 24px 24px 24px")
  (".launcher-line" :padding "4px 6px 10px 6px")
  (".launcher-glyph" :min-width "20px" :min-height "20px" :color (color :muted))
  (".launcher-query" :font-size (px 20))
  (".launcher-hint" :font-size (px 20) :color (color :muted))
  (".launcher-caret" :background-color (color :ink) :min-width "1px" :min-height (px 22))
  (".launcher-rule" :color (color :menu-rule) :min-height "1px")
  (".launcher-choice" :text-align "justify")
  (".launcher-row" :padding "5px 8px" :border-radius "6px" :text-align "left")
  (".launcher-row:hover" :background-color (color :candidate))
  (".launcher-row.on" :background-color (color :selection))
  (".launcher-art" :min-width "32px" :min-height "32px")
  (".launcher-name" :font-size (px 14))
  (".launcher-kind" :font-size (px 11) :color (color :muted)))

(defun launcher-text (it)
  (if (stringp it)
      it
      (format nil "~a ~a ~a" (getf it :name)
              (car (last (uiop:split-string (getf it :id) :separator '(#\.))))
              (car (last (uiop:split-string (first (uiop:split-string (getf it :exec)))
                                             :separator '(#\/)))))))

(defun launcher-art (it)
  (or (icon-file (if (stringp it) "utilities-terminal" (getf it :icon)))
      (icon-file "application-x-executable"
                 :kinds '("scalable/mimetypes" "48x48/mimetypes" "symbolic/mimetypes"))
      ""))

(defun launcher-row (it chosenp)
  (row :class (list "launcher-row" (and chosenp "on")) :align :center :spacing 10
       (image (launcher-art it) :class "launcher-art")
       (column (label (if (stringp it) it (getf it :name)) :class "launcher-name")
               (label (if (stringp it) "Run as a command" "Application") :class "launcher-kind"))))

(defun launcher-window (all at)
  (let* ((n (length all))
         (start (max 0 (min (- n +launcher-rows+) (- at (floor +launcher-rows+ 2))))))
    (values start (subseq all start (min n (+ start +launcher-rows+))))))

(defun launcher-tree ()
  (unless (equal "launcher" (read-on)) (return-from launcher-tree (stack)))
  (let* ((query (or (read-query) ""))
         (at (or (read-point) 0))
         (found (read-candidates))
         (all (if (and (plusp (length (string-trim " " query))) (null found))
                  (list (string-trim " " query))
                  found))
         (chosen (or (read-index) 0)))
    (multiple-value-bind (start rows) (launcher-window all chosen)
      (column :class "launcher" :align :stretch :spacing 4
              (row :class "launcher-line" :align :center :spacing 10
                   (image (or (icon-file "system-search-symbolic"
                                         :kinds '("symbolic/actions" "symbolic/apps" "scalable/actions"))
                              "")
                          :class "launcher-glyph")
                   (if (zerop (length query))
                       (row :align :center
                            (stack :class "launcher-caret")
                            (label "Open an app, or run a command" :class "launcher-hint"))
                       (row :align :center
                            (label (subseq query 0 (min at (length query))) :class "launcher-query")
                            (stack :class "launcher-caret")
                            (label (subseq query (min at (length query))) :class "launcher-query"))))
              (and rows (rule :class "launcher-rule"))
              (and rows
                   (column :align :stretch :spacing 2
                           (loop :for it :in rows
                                 :for i :from start
                                 :collect (let ((i i))
                                            (button :class "launcher-choice"
                                                    :on-click (lambda () (read-choose i))
                                                    (launcher-row it (= i chosen)))))))))))

(create-surface "launcher" #'launcher-tree :top 140 :keyboard t)

(defun launch-chosen (it)
  (cond ((stringp it)
         (when (plusp (length (string-trim " " it)))
           (run (format nil "setsid -f sh -c ~s" it))))
        (it (app-launch (getf it :id)))))

(defun launcher ()
  (unless (readingp)
    (read-from "" #'app-entries :text #'launcher-text :on "launcher"
                                :on-choose #'launch-chosen)))

(global-set-key "s-SPC" '(launcher))
(global-set-key "s-d" '(launcher))
