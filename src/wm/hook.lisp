(in-package #:harbor/wm)

(defvar *new-window-hook* nil)
(defvar *destroy-window-hook* nil)
(defvar *minimize-window-hook* nil)
(defvar *restore-window-hook* nil)
(defvar *interaction-hook* nil)
(defvar *area-hook* nil)
(defvar *place-window-hook* nil)
(defvar *focus-window-hook* nil)
(defvar *drop-window-hook* nil)
(defvar *new-output-hook* nil)
(defvar *destroy-output-hook* nil)

(defmacro add-hook (hook does) `(pushnew ,does ,hook))

(defmacro remove-hook (hook does) `(setf ,hook (remove ,does ,hook)))

(defun run-hook (hook &rest arguments)
  (dolist (does hook)
    (handler-case (apply does arguments)
      (error (c) (g:note "~a" c)))))

(defun run-hook-until (hook &rest arguments)
  (loop :for does :in hook
        :for answer := (handler-case (apply does arguments)
                         (error (c) (g:note "~a" c) nil))
        :when answer :do (return answer)))
