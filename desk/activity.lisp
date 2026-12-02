(in-package #:harbor/user)

(defsetting quiet-mode nil)

(defparameter +unix-epoch+ 2208988800)
(defparameter +kept-days+ 7)

(defun activity-dir ()
  (merge-pathnames "harbor/activity/"
                   (format nil "~a/" (or (uiop:getenv "XDG_STATE_HOME")
                                         (format nil "~a/.local/state" (uiop:getenv "HOME"))))))

(defun alive-p (pid)
  (and (integerp pid) (probe-file (format nil "/proc/~d/" pid)) t))

(defun read-task (file)
  (ignore-errors
   (with-open-file (in file)
     (let* ((*read-eval* nil)
            (*package* (find-package :keyword))
            (it (read in nil nil)))
       (when (and (listp it) (getf it :title))
         (let ((it (list* :file (namestring file) it)))
           (if (and (eq :running (getf it :state)) (getf it :pid) (not (alive-p (getf it :pid))))
               (list* :state :attention
                      :detail "It stopped without saying how it ended."
                      it)
               it)))))))

(defun stale-p (task)
  (let ((ended (getf task :ended)))
    (and ended (> (- (get-universal-time) (+ ended +unix-epoch+)) (* +kept-days+ 86400)))))

(defun tasks-now ()
  (let ((all (remove nil (mapcar #'read-task
                                 (directory (merge-pathnames (make-pathname :name :wild :type "lisp")
                                                             (activity-dir)))))))
    (dolist (it (remove-if-not #'stale-p all))
      (ignore-errors (delete-file (getf it :file))))
    (sort (remove-if #'stale-p all) #'> :key (lambda (it) (or (getf it :started) 0)))))

(defvar *tasks* (make-cell nil))

(defun tasks () (value *tasks*))

(defun refresh-tasks ()
  (let ((now (tasks-now)))
    (unless (equal now (value *tasks*)) (setf (value *tasks*) now))))

(defun running-tasks () (remove-if-not (lambda (it) (eq :running (getf it :state))) (tasks)))

(defun needing-p (it)
  (and (member (getf it :state) '(:failed :attention)) (not (getf it :seen))))

(defun needing-tasks () (remove-if-not #'needing-p (tasks)))

(defun settled-tasks ()
  (remove-if (lambda (it) (or (eq :running (getf it :state)) (needing-p it))) (tasks)))

(defun task-at (file) (find file (tasks) :key (lambda (it) (getf it :file)) :test #'equal))

(defun dismiss (task)
  (let ((plist (copy-list task)))
    (remf plist :file)
    (setf (getf plist :seen) t)
    (ignore-errors
     (with-open-file (out (getf task :file) :direction :output :if-exists :supersede)
       (with-standard-io-syntax
         (let ((*package* (find-package :keyword))) (prin1 plist out)))))
    (refresh-tasks)))

(defvar *spin* (make-cell 0))

(defun spin ()
  (when (and (running-tasks) (not (reduced-motion)))
    (setf (value *spin*) (mod (+ (value *spin*) 0.04) 1))))

(defvar *activity-ticks*
  (progn (refresh-tasks)
         (list (repeat 1 #'refresh-tasks) (repeat 1/15 #'spin))))

(watch (place 'quiet-mode)
       (lambda (subject quiet)
         (declare (ignore subject))
         (run (format nil "makoctl mode ~a do-not-disturb" (if quiet "-a" "-r"))))
       :name 'quiet-mode)

(defun clock-of (unix)
  (if unix
      (multiple-value-bind (s minute hour day month) (decode-universal-time (+ unix +unix-epoch+))
        (declare (ignore s))
        (format nil "~a ~d, ~a" (nth (1- month) +months+) day
                (if (clock-24)
                    (format nil "~2,'0d:~2,'0d" hour minute)
                    (twelve-hour (princ-to-string hour) (format nil "~2,'0d" minute)))))
      ""))

(defstyles activity ()
  (".activity-ring" :color (color :muted))
  (".activity-dot" :background-color (color :amber) :border-radius "100%"
                   :min-width "6px" :min-height "6px")
  (".glance" :background-color (color :paper) :border-radius "0 0 7px 7px"
             :border (format nil "1px solid ~a" (color :menu-edge))
             :padding "14px" :min-width "350px" :box-shadow +popup-depth+
             :margin "0 16px 16px 16px")
  (".glance-title" :font-weight "bold" :font-size (px 13))
  (".glance-task-title" :font-family "Nunito SemiBold")
  (".glance-attention" :text-align "justify")
  (".task-title" :font-weight "bold" :font-size (px 14))
  (".task-record" :font-family "monospace" :font-size (px 11) :color (color :muted)
                  :background-color (color :inset) :padding "8px" :border-radius "5px"))

(defun activity-item ()
  (let ((running (running-tasks)))
    (stack (ring :value (if running 28 0) :low 0 :high 100 :diameter 16 :thickness 2
                 :turn (if running (value *spin*) 0) :class "activity-ring")
           (and (needing-tasks)
                (positioned (stack :class "activity-dot") :x 11 :y 0 :width 6 :height 6)))))

(define-mode glancing (mode))

(setf (surface-mode "glance") 'glancing)

(defun close-glance ()
  (when (visiblep "glance")
    (hide "glance")
    (settle)))

(defun toggle-glance ()
  (if (visiblep "glance")
      (close-glance)
      (progn (when (popup-open-p) (popup-close))
             (setf (current-mode) 'glancing)
             (show "glance"))))

(define-key 'glancing "Escape" '(close-glance))

(add-hook *interaction-hook* (lambda (w) (declare (ignore w)) (close-glance)))

(defvar *chosen-task* (make-cell nil))
(defvar *activity-view* (make-cell :all))

(defun open-task (task)
  (close-glance)
  (setf (value *activity-view*) (if (needing-p task) :needing :all)
        (value *chosen-task*) (getf task :file))
  (show-app 'activity))

(defsurface glance (:top 26 :right 8 :keyboard t)
  (let ((running (running-tasks))
        (needing (needing-tasks)))
    (column :class "glance" :spacing 12 :align :stretch
            (row :align :center
                 (label "Activity" :class "glance-title")
                 (gap :expand 1)
                 (and (quiet-mode) (caption "Quiet mode is on")))
            (if (or running needing)
                (column :spacing 8 :align :stretch
                        (mapcar (lambda (it)
                                  (row :spacing 10 :align :center
                                       (ring :value 28 :low 0 :high 100 :diameter 14 :thickness 2
                                             :turn (value *spin*) :class "activity-ring")
                                       (column (label (getf it :title) :class "glance-task-title")
                                               (caption (or (getf it :stage) "Working")))))
                                running)
                        (mapcar (lambda (it)
                                  (let ((it it))
                                    (button :class "glance-attention"
                                            :on-click (lambda () (open-task it))
                                            (attention (format nil "~a: ~a" (getf it :title)
                                                               (or (getf it :detail) "needs a look"))))))
                                needing))
                (caption "Nothing is running, and nothing needs you."))
            (row :spacing 8 :align :center
                 (checkbox "Quiet mode" 'quiet-mode)
                 (gap :expand 1)
                 (command "Open Activity…" (lambda () (close-glance) (show-app 'activity)))))))

(defun view-label (view)
  (ecase view (:all "All activity") (:needing "Needs attention") (:history "History")))

(defun in-view ()
  (ecase (value *activity-view*)
    (:all (tasks)) (:needing (needing-tasks)) (:history (settled-tasks))))

(defvar *details* (make-cell nil))

(defun task-line (file)
  (let ((it (task-at file)))
    (if it
        (format nil "~a  ·  ~a" (getf it :title)
                (case (getf it :state)
                  (:running "running")
                  ((:failed :attention) (if (getf it :seen) "looked at" "needs attention"))
                  (t "done")))
        "")))

(defun task-detail (it)
  (column :spacing 10 :align :stretch
          (row :spacing 10 :align :center
               (label (getf it :title) :class "task-title")
               (gap :expand 1)
               (case (getf it :state)
                 (:running (caption (or (getf it :stage) "Running")))
                 ((:failed :attention) (attention (if (getf it :seen) "Looked at" "Needs attention")))
                 (t (success "Done"))))
          (and (getf it :detail) (label (getf it :detail) :class "kit-label"))
          (and (getf it :safe) (label (getf it :safe) :class "kit-label"))
          (caption (format nil "From ~a, started ~a~@[, ended ~a~]"
                           (or (getf it :owner) "a program") (clock-of (getf it :started))
                           (and (getf it :ended) (clock-of (getf it :ended)))))
          (row :spacing 8
               (and (getf it :action)
                    (command (or (getf it :action-label) "Open")
                             (lambda () (run (getf it :action)) (dismiss it))
                             :kind :primary))
               (and (needing-p it) (command "Dismiss" (lambda () (dismiss it))))
               (and (getf it :record)
                    (command (if (value *details*) "Hide Details" "Show Details")
                             (lambda () (setf (value *details*) (not (value *details*))))))
               (gap :expand 1))
          (and (value *details*) (getf it :record)
               (label (getf it :record) :class "task-record"))))

(defapp activity (:title "Activity" :width 780 :height 500 :icon "utilities-system-monitor")
  (row :align :stretch :expand 1
       (sidebar (list-rows '(:all :needing :history) *activity-view* :text #'view-label))
       (column :class "kit-content" :spacing 16 :align :stretch :expand 1
               (heading (view-label (value *activity-view*)))
               (let ((files (mapcar (lambda (it) (getf it :file)) (in-view))))
                 (if files
                     (let ((chosen (or (find (value *chosen-task*) files :test #'equal)
                                       (first files))))
                       (column :spacing 16 :align :stretch
                               (list-rows files *chosen-task* :text #'task-line)
                               (task-detail (task-at chosen))))
                     (caption "Nothing here."))))))
