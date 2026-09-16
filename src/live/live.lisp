(defpackage #:sill/live
  (:use #:cl)
  (:local-nicknames (#:g #:sill/graph) (#:ui #:sill/ui) (#:wl #:sill/wayland))
  (:export #:start #:stop #:running-p #:*port* #:*interface*
           #:stir #:on-wayland #:on-work #:screen))
(in-package #:sill/live)

;;; A window manager you cannot talk to while it runs is one you can only
;;; restart. This is the same slynk an editor connects to anywhere else; what
;;; is particular to sill is which thread a form runs on, and that a function
;;; redefined under a running image has moved nothing any surface read.

(defvar *port* 4005)
(defvar *interface* "127.0.0.1")
(defvar *running* nil)

(defun running-p () (and *running* t))

(defun start (&key (port *port*) (interface *interface*))
  (unless *running*
    (funcall (uiop:find-symbol* :create-server :slynk)
             :port port :interface interface :dont-close t)
    (setf *running* port)
    (g:note "slynk is listening on ~a:~d" interface port))
  *running*)

(defun stop ()
  (when *running*
    (funcall (uiop:find-symbol* :stop-server :slynk) *running*)
    (setf *running* nil))
  nil)

(defun screen () (first (wl:screens)))

;;; Which thread a form runs on. Every wayland proxy belongs to the wayland
;;; thread and nothing else may touch one; everything a surface is worked out
;;; from belongs to the work thread. A form typed at an editor is on neither.

(defun %there (hand thunk what)
  (let ((gate (bordeaux-threads:make-semaphore))
        (said nil)
        (broke nil))
    (funcall hand
             (lambda ()
               (unwind-protect
                    (handler-case (setf said (multiple-value-list (funcall thunk)))
                      (error (c) (setf broke c)))
                 (bordeaux-threads:signal-semaphore gate))))
    (unless (bordeaux-threads:wait-on-semaphore gate :timeout 10)
      (error "~a did not answer within ten seconds" what))
    (if broke (error broke) (values-list said))))

(defmacro on-wayland (&body body)
  `(let ((s (screen)))
     (if s
         (%there (lambda (thunk) (wl:hand (wl:pump s) thunk))
                 (lambda () ,@body) "the wayland thread")
         (progn ,@body))))

(defmacro on-work (&body body)
  `(let ((s (screen)))
     (if s
         (%there (lambda (thunk) (wl:tell s thunk))
                 (lambda () ,@body) "the work thread")
         (progn ,@body))))

;;; What a redefinition needs. Nothing a surface read has moved, so the memo
;;; still stands and the builder would not run again; this says the code did.

(defun stir (&rest names)
  (g:forget (ui:faces))
  (g:forget (ui:sheet))
  (let ((all (if names
                 (remove nil (mapcar #'ui:surface names))
                 (ui:surfaces))))
    (dolist (each all)
      (g:forget (ui:tree each)))
    (mapcar #'ui:name all)))
