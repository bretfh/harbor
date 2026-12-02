(in-package #:harbor/test)

(def-suite kit :in all)
(in-suite kit)

(defun built (app) (g:value (ui:tree (ui:surface (harbor/kit::app-name app)))))

(defun typed (app &rest chords)
  (let ((harbor/kit::*active-app* app))
    (mode:with-mode 'harbor/kit::kit
      (dolist (chord chords)
        (built app)
        (mode:press chord))
      (built app))))

(defmacro with-probe ((app &rest cells) &body body)
  `(let (,@(loop :for c :in cells :collect `(,c (g:make-cell nil))))
     (let ((,app (defapp kit-probe (:title "Probe")
                   (column (checkbox "One" ,(first cells))
                           (field ,(second cells) :placeholder "Name")
                           (dropdown ,(third cells) '(("Apple" :a) ("Banana" :b)
                                                      ("Cherry" :c :disabled "Out of season")
                                                      ("Date" :d)))
                           (command "Go" (lambda () (setf (g:value ,(fourth cells)) t)))))))
       (setf (g:value ,(third cells)) :a)
       (built ,app)
       ,@body)))

(test tab-walks-the-controls-in-order-and-wraps
  (with-probe (app one name fruit went)
    (is (equal '("check:One") (progn (typed app "TAB") (list (app-focus app)))))
    (typed app "TAB" "TAB")
    (is (search "dropdown:" (app-focus app)))
    (typed app "TAB" "TAB")
    (is (string= "check:One" (app-focus app)))
    (typed app "S-TAB")
    (is (string= "command:Go" (app-focus app)))))

(test space-and-return-act-on-what-has-focus
  (with-probe (app one name fruit went)
    (typed app "TAB" "space")
    (is (eq t (g:value one)))
    (typed app "space")
    (is (null (g:value one)))
    (typed app "S-TAB" "RET")
    (is (eq t (g:value went)))))

(test a-field-edits-like-a-line-and-writes-its-place
  (with-probe (app one name fruit went)
    (typed app "TAB" "TAB" "h" "i" "space" "t" "h" "e" "r" "e" "DEL" "C-a" "o" "space")
    (is (string= "o hi ther" (g:value name)))
    (typed app "C-k")
    (is (string= "o " (g:value name)))))

(test a-dropdown-steps-over-disabled-choices-and-commits-from-the-keyboard
  (with-probe (app one name fruit went)
    (typed app "TAB" "TAB" "TAB" "RET")
    (is (g:value (harbor/kit::popover-cell app)))
    (typed app "Down" "Down")
    (is (eql 3 (getf (g:value (harbor/kit::popover-cell app)) :at)))
    (typed app "RET")
    (is (eq :d (g:value fruit)))
    (is (null (g:value (harbor/kit::popover-cell app))))
    (typed app "Down" "b" "Escape")
    (is (eq :d (g:value fruit)))
    (typed app "Down" "b" "RET")
    (is (eq :b (g:value fruit)))))

(test a-sheet-blocks-its-window-and-escape-takes-the-first-answer
  (with-probe (app one name fruit went)
    (let ((answered nil))
      (ask "Throw it out?" :app app
                           :commands (list (list "Keep" (lambda () (setf answered :kept)))
                                           (list "Throw Out" (lambda () (setf answered :thrown))
                                                 :destructive)))
      (built app)
      (is (string= "sheet:Keep" (app-focus app)))
      (is (equal '("sheet:Keep" "sheet:Throw Out")
                 (mapcar #'first (harbor/kit::focusables app))))
      (typed app "Escape")
      (is (eq :kept answered))
      (is (not (sheet-open-p app)))
      (ask "Throw it out?" :app app
                           :commands (list (list "Keep" nil)
                                           (list "Throw Out" (lambda () (setf answered :thrown)))))
      (typed app "TAB" "RET")
      (is (eq :thrown answered)))))

(test a-setting-is-saved-where-it-is-read-back
  (let ((dir (format nil "~a/harbor-kit-~d/" (uiop:temporary-directory) (random 1000000)))
        (was (uiop:getenv "XDG_STATE_HOME")))
    (unwind-protect
         (progn
           (sb-posix:setenv "XDG_STATE_HOME" dir 1)
           (setf (larger-text) t)
           (loop :repeat 100 :until (probe-file (settings-file)) :do (sleep 0.02))
           (is (eq t (getf (with-open-file (in (settings-file)) (read in)) :larger-text)))
           (is (equal "16px" (px 13))))
      (setf (larger-text) nil)
      (sleep 0.1)
      (if was (sb-posix:setenv "XDG_STATE_HOME" was 1) (sb-posix:unsetenv "XDG_STATE_HOME"))
      (uiop:delete-directory-tree (pathname dir) :validate t :if-does-not-exist :ignore))))
