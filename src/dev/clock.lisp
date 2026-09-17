(in-package #:sill/dev)

(defun %part (name)
  (multiple-value-bind (second minute hour day month year weekday)
      (decode-universal-time (get-universal-time))
    (ecase name
      (:second second)
      (:minute (format nil "~2,'0d" minute))
      (:hour (format nil "~2,'0d" hour))
      (:day day)
      (:month month)
      (:year year)
      (:weekday weekday))))

(defdevice clock :describes "the time, a reading each" :refreshes 1)

(defdriver clock ()
  (second  :reads (%part :second)  :else 0)
  (minute  :reads (%part :minute)  :else "00")
  (hour    :reads (%part :hour)    :else "00")
  (day     :reads (%part :day)     :else 1)
  (month   :reads (%part :month)   :else 1)
  (year    :reads (%part :year)    :else 2000)
  (weekday :reads (%part :weekday) :else 0))
