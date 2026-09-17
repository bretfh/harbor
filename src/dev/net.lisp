(in-package #:sill/dev)

(defun %wifi ()
  (let (found)
    (dolist (line (sh:lines (sh:sh "nmcli -t -f IN-USE,SSID,SIGNAL,SECURITY device wifi"))
                  (sort (nreverse found) #'> :key (lambda (each) (getf each :signal))))
      (let ((parts (uiop:split-string line :separator '(#\:))))
        (when (and (>= (length parts) 4) (plusp (length (second parts))))
          (push (list :ssid (second parts)
                      :signal (or (parse-integer (third parts) :junk-allowed t) 0)
                      :secure (plusp (length (string-trim " " (fourth parts))))
                      :in-use (equal "*" (first parts)))
                found))))))

(defun %route-device ()
  (let* ((said (sh:sh "ip -o route get 1.1.1.1 2>/dev/null"))
         (at (search " dev " said)))
    (when at (first (sh:words (subseq said (+ at 5)))))))

(defdevice net
  :describes "what is connected, and what else is in the air")

(defdriver net (:needs "nmcli" :announces '("nmcli monitor"))
  (connection :else "offline"
              :reads (said-or-nothing
                      (or (sh:first-line
                           (sh:sh "nmcli -t -f NAME connection show --active"))
                          "")))
  (online :reads (and (search "connected" (sh:sh "nmcli -t -f STATE general")) t))
  (wifi :reads  (%wifi)
        :writes (lambda (said)
                  (if (eq :rescan said)
                      (sh:argv "nmcli" "device" "wifi" "rescan")
                      (sh:argv "nmcli" "device" "wifi" "connect" said))
                  t)))

(defdriver net (:needs "ip" :refreshes 10)
  (connection :reads (%route-device) :else "offline")
  (online :reads (plusp (length (sh:sh "ip -o route show default 2>/dev/null")))))
