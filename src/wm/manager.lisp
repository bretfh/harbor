(in-package #:harbor/wm)

(defclass wm ()
  ((manager :initarg :manager :reader manager)
   (screen  :initarg :screen  :reader screen-of :initform nil)
   (pending :initform nil     :accessor pending-of)
   (published :initform nil   :accessor published-of)
   (layers  :initarg :layers  :accessor layers  :initform nil)
   (chords  :initarg :chords  :accessor chords-of :initform nil)
   (grabbed :initform nil     :accessor grabbed)
   (defaultp :initform nil    :accessor defaultp)
   (windows :initform nil     :accessor windows-of)
   (stacking :initform nil    :accessor stacking-of)
   (minimizing :initform 0    :accessor minimizing)
   (outputs :initform nil     :accessor outputs-of)
   (seats   :initform nil     :accessor seats)
   (focused :initform nil     :accessor focused-of)
   (dragging :initform nil    :accessor dragging)
   (drag-seat :initform nil   :accessor drag-seat)
   (drag-from :initform nil   :accessor drag-from)
   (drag-edges :initform nil  :accessor drag-edges)
   (drag-delta :initform nil  :accessor drag-delta)
   (op-started :initform nil  :accessor op-started)
   (op-ending :initform nil   :accessor op-ending)
   (pointer-at :initform nil  :accessor pointer-at)
   (pointer-window :initform nil :accessor pointer-window)
   (pointer-over :initform nil :accessor pointer-over)
   (activating :initform nil :accessor activating)
   (armed :initform nil :accessor armed)
   (counter :initform 0       :accessor counter)
   (space-focus :initform (make-hash-table) :reader space-focus)
   (on-render :initarg :on-render :accessor on-render :initform nil)
   (capturer :initform nil    :accessor capturer-of)
   (dirty   :initform t       :accessor dirty)))

(defvar *windows* (g:name-place 'windows (g:make-cell nil)))

(defvar *outputs* (g:name-place 'outputs (g:make-cell nil)))

(defvar *current* (g:name-place 'current-window (g:make-cell nil)))

(defvar *stacking* (g:name-place 'stacking (g:make-cell nil)))

(defvar *space* (g:name-place 'space (g:make-cell 1)))

(defun current-space () (g:value *space*))

(defvar *layout* (g:name-place 'layout (g:make-cell (make-instance 'tall))))

(defun windows () (g:value *windows*))

(defun outputs () (g:value *outputs*))

(defun current-window () (g:value *current*))

(defun stacking () (g:value *stacking*))

(defun layout () (g:value *layout*))

(defun (setf layout) (it) (setf (g:value *layout*) it))

(defun bind-chords (w chords)
  (%later w (list :bind chords))
  chords)

(defun cycle (w)
  (when (and w (manager w))
    (river-window-manager-v1.manage-dirty (manager w))
    t))

(defun %later (w &rest wants)
  (let ((s (screen-of w)))
    (flet ((put ()
             (setf (pending-of w) (append (pending-of w) wants))
             (cycle w)))
      (if s (wl:on-wayland s #'put) (put))))
  t)

(defvar *wm* nil)
