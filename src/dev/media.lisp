(in-package #:sill/dev)

(defun %player (player what)
  (sh:sh "playerctl~@[ -p ~a~] ~a 2>/dev/null" player what))

(defun %meta (player key)
  (said-or-nothing (%player player (format nil "metadata ~a" key))))

(defun %tells (player verb)
  (lambda (said)
    (declare (ignore said))
    (apply #'sh:argv "playerctl"
           (append (when player (list "-p" player)) (list verb)))
    t))

(defdevice media :describes "what is playing, through mpris")

(defdriver media
    (:needs "playerctl" :takes (player)
     :announces (list (format nil "playerctl~@[ -p ~a~] --follow status" player)))
  (status   :reads (let ((said (%player player "status")))
                     (cond ((search "Playing" said) :playing)
                           ((search "Paused" said) :paused)
                           ((plusp (length said)) :stopped))))
  (title    :reads (%meta player "xesam:title"))
  (artist   :reads (%meta player "xesam:artist"))
  (album    :reads (%meta player "xesam:album"))
  (art      :reads (%meta player "mpris:artUrl"))
  (position :reads (sh:number-in (%player player "position")) :else 0)
  (length   :else 0
             :reads (let ((said (%meta player "mpris:length")))
                      (when said
                        (let ((n (sh:number-in said))) (when n (round n 1000000))))))
  (play     :reads "play"     :writes (%tells player "play"))
  (pause    :reads "pause"    :writes (%tells player "pause"))
  (next     :reads "next"     :writes (%tells player "next"))
  (previous :reads "previous" :writes (%tells player "previous"))
  (stop     :reads "stop"     :writes (%tells player "stop")))
