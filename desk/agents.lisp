(in-package #:harbor/user)

(defparameter *agents-file* "dots/agents.lisp")
(defparameter *agents-refresh* "dots-agents")
(defparameter +agents-every+ 900)

(defun state-file (rel)
  (format nil "~a/~a" (or (uiop:getenv "XDG_STATE_HOME")
                          (format nil "~a/.local/state" (uiop:getenv "HOME")))
          rel))

(defun read-agent-reports ()
  (ignore-errors
   (with-open-file (in (state-file *agents-file*))
     (let* ((*read-eval* nil)
            (*package* (find-package :cl-user))
            (it (read in nil nil)))
       (and (listp it) it)))))

(defvar *agent-reports* (make-cell nil))

(defun agent-reports () (value *agent-reports*))

(defun refresh-agent-reports ()
  (let ((now (read-agent-reports)))
    (unless (equal now (value *agent-reports*)) (setf (value *agent-reports*) now))))

(defun update-agent-reports ()
  (run (format nil "~a >/dev/null 2>&1" *agents-refresh*)))

(defvar *agents-ticks*
  (progn (refresh-agent-reports)
         (update-agent-reports)
         (list (repeat 5 #'refresh-agent-reports)
               (repeat +agents-every+ #'update-agent-reports))))

(defun token-count (n)
  (cond ((>= n 1000000) (format nil "~,1fM" (/ n 1000000.0)))
        ((>= n 1000) (format nil "~,1fk" (/ n 1000.0)))
        (t (princ-to-string n))))

(defun limit-text (limit)
  (format nil "~a% of the ~d-day limit, resets ~a"
          (getf limit :used)
          (round (or (getf limit :window-minutes) 0) 1440)
          (clock-of (getf limit :resets-at))))

(defstyles agents ()
  (".agent-name" :font-weight "bold" :font-size (px 14)))

(defun agent-row (it)
  (let ((command (getf it :command))
        (limit (getf it :limit)))
    (row :spacing 12 :align :center
         (column :spacing 2
                 (row :spacing 8 :align :center
                      (label (getf it :agent) :class "agent-name")
                      (and (getf it :default) (caption "default")))
                 (caption (if (getf it :models)
                              (format nil "~{~a~^, ~}" (getf it :models))
                              "no model seen")))
         (gap :expand 1)
         (column :spacing 2 :align :end
                 (label (format nil "~d session~:p" (getf it :sessions)) :class "kit-label")
                 (caption (format nil "~a in, ~a out"
                                  (token-count (getf it :input)) (token-count (getf it :output))))
                 (and limit (caption (limit-text limit))))
         (and command
              (command "Open" (lambda () (run (format nil "setsid -f ~a" command)))
                       :key (format nil "open:~a" (getf it :agent)))))))

(defapp agents (:title "Agents" :width 560 :height 420 :icon "utilities-terminal")
  (column :align :stretch :expand 1
          (column :class "kit-content" :spacing 18 :align :stretch :expand 1
                  (heading "Agents")
                  (let ((all (agent-reports)))
                    (if all
                        (apply #'section (format nil "Last ~d days" (getf (first all) :days))
                               (mapcar #'agent-row all))
                        (caption "No agent has reported yet."))))
          (footer (command "Refresh" #'update-agent-reports)
                  (gap :expand 1)
                  (command "Done" (lambda () (close-app 'agents)) :kind :primary))))
