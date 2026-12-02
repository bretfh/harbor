(defpackage #:harbor/live
  (:use #:cl)
  (:local-nicknames (#:g #:harbor/graph) (#:ui #:harbor/ui) (#:wl #:harbor/wayland))
  (:export #:start-slynk #:stop-slynk #:slynk-running-p #:*port* #:*interface*
           #:refresh #:on-wayland #:on-work #:current-screen))
(in-package #:harbor/live)

(defvar *port* 4005)
(defvar *interface* "127.0.0.1")
(defvar *running* nil)

(defun slynk-running-p () (and *running* t))

(defun start-slynk (&key (port *port*) (interface *interface*))
  (unless *running*
    (funcall (uiop:find-symbol* :create-server :slynk)
             :port port :interface interface :dont-close t)
    (setf *running* port)
    (g:note "slynk is listening on ~a:~d" interface port))
  *running*)

(defun stop-slynk ()
  (when *running*
    (funcall (uiop:find-symbol* :stop-server :slynk) *running*)
    (setf *running* nil))
  nil)

(defun current-screen () (first (wl:screens)))

(defun %there (hand thunk what)
  (let ((gate (bordeaux-threads:make-semaphore))
        (answer nil)
        (broke nil))
    (funcall hand
             (lambda ()
               (unwind-protect
                    (handler-case (setf answer (multiple-value-list (funcall thunk)))
                      (error (c) (setf broke c)))
                 (bordeaux-threads:signal-semaphore gate))))
    (unless (bordeaux-threads:wait-on-semaphore gate :timeout 10)
      (error "~a did not answer within ten seconds" what))
    (if broke (error broke) (values-list answer))))

(defmacro on-wayland (&body body)
  `(let ((s (current-screen)))
     (if s
         (%there (lambda (thunk) (wl:on-wayland s thunk))
                 (lambda () ,@body) "the wayland thread")
         (progn ,@body))))

(defmacro on-work (&body body)
  `(let ((s (current-screen)))
     (if s
         (%there (lambda (thunk) (wl:on-work s thunk))
                 (lambda () ,@body) "the work thread")
         (progn ,@body))))

(defun refresh (&rest names)
  (g:forget (ui:faces))
  (g:forget (ui:sheet))
  (let ((all (if names
                 (remove nil (mapcar #'ui:surface names))
                 (ui:surfaces))))
    (dolist (each all)
      (g:forget (ui:tree each)))
    (mapcar #'ui:name all)))
