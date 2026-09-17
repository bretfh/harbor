(in-package #:sill/dev)

(defvar *sampled* nil)
(defvar *busy* nil)

(defun %file (path)
  (when (probe-file path)
    (ignore-errors (uiop:read-file-string path))))

(defun %busy ()
  (let* ((line (first (sh:lines (%file "/proc/stat"))))
         (numbers (loop :for word :in (rest (uiop:split-string
                                             (string-trim " " (or line ""))
                                             :separator '(#\Space)))
                        :for n := (and (plusp (length word))
                                       (every #'digit-char-p word)
                                       (parse-integer word))
                        :when n :collect n))
         (total (reduce #'+ numbers :initial-value 0))
         (idle (+ (or (nth 3 numbers) 0) (or (nth 4 numbers) 0)))
         (had *sampled*))
    (setf *sampled* (cons total idle))
    (if (and had (consp had) (plusp (- total (car had))))
        (let ((moved (- total (car had))) (still (- idle (cdr had))))
          (max 0 (min 100 (round (* 100 (- moved still)) moved))))
        0)))

(defun %cpu ()
  (let ((now (get-internal-real-time))
        (had *busy*))
    (cond ((and had (< (- now (cdr had)) internal-time-units-per-second)) (car had))
          (t (let ((said (%busy))) (setf *busy* (cons said now)) said)))))

(defun %ram ()
  (let ((total 0) (free 0))
    (dolist (line (sh:lines (%file "/proc/meminfo")))
      (cond ((eql 0 (search "MemTotal:" line))
             (setf total (or (sh:number-in line) 0)))
            ((eql 0 (search "MemAvailable:" line))
             (setf free (or (sh:number-in line) 0)))))
    (if (plusp total) (round (* 100 (- total free)) total) 0)))

(defun %temp ()
  (dolist (sensor (directory "/sys/class/hwmon/*/") 0)
    (let ((name (string-trim '(#\Newline)
                             (or (%file (merge-pathnames "name" sensor)) ""))))
      (when (member name '("k10temp" "coretemp" "zenpower") :test #'equal)
        (let ((raw (sh:number-in (%file (merge-pathnames "temp1_input" sensor)))))
          (when raw (return (round raw 1000))))))))

(defun %disk ()
  (let* ((said (sh:sh "df -P / | tail -1"))
         (pct (find-if (lambda (word) (find #\% word)) (sh:words said))))
    (or (and pct (sh:number-in pct)) 0)))

(defun %uptime ()
  (round (or (sh:number-in (%file "/proc/uptime")) 0)))

(defun %load ()
  (mapcar (lambda (w) (or (ignore-errors (cl:read-from-string w)) 0))
          (subseq (uiop:split-string
                   (string-trim '(#\Newline) (or (%file "/proc/loadavg") ""))
                   :separator '(#\Space))
                  0 3)))

(defdevice sys
  :describes "the machine: cpu, ram, disk, temperature, uptime, load"
  :refreshes 3)

(defdriver sys ()
  (cpu    :reads (%cpu)    :else 0)
  (ram    :reads (%ram)    :else 0)
  (disk   :reads (%disk)   :else 0)
  (temp   :reads (%temp)   :else 0)
  (uptime :reads (%uptime) :else 0)
  (load   :reads (%load)   :else nil)
  (user   :reads (uiop:getenv "USER") :else "user")
  (host   :reads (uiop:hostname)      :else "host"))
