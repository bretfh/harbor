(defpackage #:harbor/wayland
  (:use #:cl #:wayflan-client #:wayflan-client.xdg-shell #:harbor/wayland/protocol)
  (:local-nicknames (#:ui #:harbor/ui) (#:g #:harbor/graph) (#:paint #:harbor/paint)
                    (#:wayflan #:xyz.shunter.wayflan.wire) (#:shm #:posix-shm))
  (:export
   #:screen #:open-screen #:close-screen #:beat #:availablep #:screens
   #:display #:shell #:pump #:wm #:keys #:pointer #:of
   #:on-work #:on-wayland #:on-manage #:on-render #:on-grab #:on-place #:on-pointer-over
   #:re-place
   #:on-pointer #:on-keyboard #:on-key #:on-chord
   #:pane #:panes #:grabs #:grabbing-pane #:pane-by-proxy #:proxy #:chrome
   #:open-pane #:close-pane #:open-decoration #:move-decoration #:decorationp #:chromep #:render #:place #:name
   #:where #:rect #:output #:outputs-of #:dirty #:tree #:width #:height
   #:outputs #:output-by-global #:output-named #:output-name #:output-scale
   #:output-holding #:scale #:shm
   #:*lock-hook* #:idle-after #:forget-idle #:lockedp))
(in-package #:harbor/wayland)

(defconstant +af-unix+ 1)
(defconstant +sock-stream+ 1)
(defconstant +pollin+ 1)
(defconstant +pollerr+ 8)
(defconstant +pollhup+ 16)

(cffi:defcstruct pollfd
  (fd :int)
  (events :short)
  (revents :short))

(defclass display ()
  ((of :initarg :of :reader of)
   (fd :initarg :fd :reader fd)))

(defun path ()
  (let ((name (uiop:getenv "WAYLAND_DISPLAY"))
        (dir (uiop:getenv "XDG_RUNTIME_DIR")))
    (unless (and name (plusp (length name)))
      (error "WAYLAND_DISPLAY is unset"))
    (cond ((char= (char name 0) #\/) name)
          ((and dir (plusp (length dir))) (format nil "~a/~a" dir name))
          (t (error "XDG_RUNTIME_DIR is unset")))))

(defun connect ()
  (let ((where (path))
        (fd (cffi:foreign-funcall "socket"
                                  :int +af-unix+ :int +sock-stream+ :int 0 :int)))
    (when (minusp fd) (error "cannot open a socket for ~a" where))
    (let ((socket (make-instance 'wayflan:data-socket :fd fd)))
      (wayflan:connect socket where)
      (make-instance 'display :of (wl-display-connect socket) :fd fd))))

(defun dispatch (d)
  (let ((it (of d)))
    (loop :while (wl-display-listen it)
          :do (wl-display-dispatch-event it))))

(defun disconnect (d) (wl-display-disconnect (of d)))

(defun wait (d p timeout)
  (cffi:with-foreign-object (fds '(:struct pollfd) 2)
    (let ((connection (cffi:mem-aptr fds '(:struct pollfd) 0))
          (queue (cffi:mem-aptr fds '(:struct pollfd) 1)))
      (setf (cffi:foreign-slot-value connection '(:struct pollfd) 'fd) (fd d)
            (cffi:foreign-slot-value connection '(:struct pollfd) 'events) +pollin+
            (cffi:foreign-slot-value connection '(:struct pollfd) 'revents) 0
            (cffi:foreign-slot-value queue '(:struct pollfd) 'fd) (wake-in p)
            (cffi:foreign-slot-value queue '(:struct pollfd) 'events) +pollin+
            (cffi:foreign-slot-value queue '(:struct pollfd) 'revents) 0)
      (let ((ready (cffi:foreign-funcall "poll"
                                         :pointer fds :unsigned-long 2
                                         :int timeout :int)))
        (when (and (plusp ready)
                   (plusp (logand (logior +pollerr+ +pollhup+)
                                  (cffi:foreign-slot-value connection '(:struct pollfd)
                                                           'revents))))
          (error 'wl-socket-error :summary "the compositor hung up"))
        (and (plusp ready)
             (plusp (logand +pollin+
                            (cffi:foreign-slot-value queue '(:struct pollfd)
                                                     'revents))))))))

(defparameter +nonblock+ 2048)

(defstruct (pump (:constructor %pump))
  wake-in
  wake-out
  (queue nil))

(defun make-pump ()
  (multiple-value-bind (in out) (sb-unix:unix-pipe)
    (unless in (error "cannot open the wake pipe"))
    (cffi:foreign-funcall "fcntl" :int in :int 4 :int +nonblock+ :int)
    (%pump :wake-in in :wake-out out)))

(defun close-pump (p)
  (ignore-errors
    (sb-unix:unix-close (pump-wake-in p)))
  (ignore-errors
    (sb-unix:unix-close (pump-wake-out p)))
  p)

(defun wake-in (p) (pump-wake-in p))

(defun wake (p)
  (cffi:with-foreign-object (byte :unsigned-char)
    (setf (cffi:mem-ref byte :unsigned-char) 1)
    (cffi:foreign-funcall "write"
                          :int (pump-wake-out p) :pointer byte :long 1 :long)))

(defun %hand (p thunk)
  (sb-ext:atomic-update (pump-queue p) (lambda (had) (cons thunk had)))
  (wake p))

(defun drain (p)
  (dolist (thunk (nreverse (g:emptied (pump-queue p))))
    (g:noting "the screen queue" (funcall thunk))))

(defun drain-wake (p)
  (cffi:with-foreign-object (buffer :unsigned-char 256)
    (cffi:foreign-funcall "read" :int (pump-wake-in p)
                                 :pointer buffer :long 256 :long)))
