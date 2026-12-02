(in-package #:harbor/kit)

(defun %c (role) (ui:color role))

(defun %edge (role &optional (width 1)) (format nil "~dpx solid ~a" width (%c role)))

(defun %ring () (format nil "0 0 0 2px ~a" (%c :focus)))

(defun %raised () "0 1px 1px #17171726")

(defun %rules ()
  `(("*" :font-family "Nunito" :font-size ,(px 12) :color ,(%c :ink))

    (".kit-window" :background-color ,(%c :paper))
    (".kit-content" :padding "24px")
    (".kit-heading" :font-size ,(px 18) :font-weight "bold")
    (".kit-section" :font-family "Nunito SemiBold" :font-size ,(px 13)
                    :padding "0 0 2px 0")
    (".kit-note" :font-size ,(px 11) :color ,(%c :muted))
    (".kit-label" :font-size ,(px 12))
    (".kit-toolbar" :background-image ,(gradient :toolbar-top :toolbar-bottom)
                    :border-bottom ,(%edge :title-rule) :padding "6px 12px"
                    :min-height "34px")
    (".kit-footer" :background-color ,(%c :footer) :border-top ,(%edge :menu-rule)
                   :padding "4px 12px" :min-height "24px")
    (".kit-sidebar" :background-color ,(%c :sidebar) :padding "12px 8px"
                    :min-width "170px")

    (".kit-command" :background-image ,(gradient :button-top :button-bottom)
                    :border ,(%edge :edge) :border-radius "13px" :padding "4px 13px"
                    :min-height "26px" :box-shadow ,(%raised))
    (".kit-command:hover" :background-image ,(gradient :hover-top :hover-bottom)
                          :border ,(%edge :hover-edge))
    (".kit-command .kit-command-text" :font-family "Nunito SemiBold" :font-size ,(px 12))
    (".kit-command.primary" :background-image ,(gradient :primary-top :primary-bottom)
                            :border ,(%edge :primary-edge))
    (".kit-command.restart" :background-image ,(gradient :restart-top :restart-bottom)
                            :border ,(%edge :restart-bottom))
    (".kit-command.destructive" :background-image ,(gradient :danger-top :danger-bottom)
                                :border ,(%edge :danger-bottom))
    (".kit-command.primary .kit-command-text" :color ,(%c :primary-ink) :font-weight "bold"
                                              :font-family "Nunito")
    (".kit-command.restart .kit-command-text" :color ,(%c :primary-ink) :font-weight "bold"
                                              :font-family "Nunito")
    (".kit-command.destructive .kit-command-text" :color ,(%c :primary-ink)
                                                  :font-weight "bold" :font-family "Nunito")
    (".kit-command.off" :background-image "none" :background-color ,(%c :disabled)
                        :border ,(%edge :disabled-edge) :box-shadow "none")
    (".kit-command.off .kit-command-text" :color ,(%c :disabled-ink))

    (".kit-focused" :box-shadow ,(%ring))
    (".kit-command.kit-focused" :box-shadow ,(format nil "~a, ~a" (%ring) (%raised)))

    (".kit-choice" :padding "3px 4px" :border-radius "4px" :text-align "left")
    (".kit-box" :min-width "15px" :min-height "15px" :border ,(%edge :edge)
                :border-radius "4px" :background-color ,(%c :field))
    (".kit-box.on" :background-color ,(%c :control) :border ,(%edge :control))
    (".kit-box.off" :background-color ,(%c :disabled) :border ,(%edge :disabled-edge))
    (".kit-dot" :min-width "15px" :min-height "15px" :border ,(%edge :edge)
                :border-radius "100%" :background-color ,(%c :field))
    (".kit-dot.on" :border ,(%edge :control 5))
    (".kit-tick" :color ,(%c :primary-ink) :min-width "11px" :min-height "11px")
    (".kit-choice.off .kit-label" :color ,(%c :disabled-ink))

    (".kit-segments" :border ,(%edge :edge) :border-radius "6px"
                     :background-image ,(gradient :button-top :button-bottom))
    (".kit-segment" :padding "4px 12px" :min-height "24px" :border-radius "5px")
    (".kit-segment:hover" :background-color ,(%c :hover-bottom))
    (".kit-segment.on" :background-color ,(%c :segment)
                       :border-bottom ,(%edge :segment-edge 2))
    (".kit-segment.on .kit-label" :color ,(%c :segment-ink) :font-weight "bold")

    (".kit-field" :background-color ,(%c :field) :border ,(%edge :edge)
                  :border-radius "5px" :padding "4px 8px" :min-height "28px"
                  :min-width "180px")
    (".kit-field:hover" :border ,(%edge :hover-edge))
    (".kit-field.invalid" :border ,(%edge :invalid 2))
    (".kit-field-hint" :color ,(%c :muted))
    (".kit-caret" :background-color ,(%c :ink) :min-width "1px" :min-height ,(px 15))
    (".kit-invalid" :color ,(%c :invalid) :font-size ,(px 11))

    (".kit-dropdown" :background-image ,(gradient :button-top :button-bottom)
                     :border ,(%edge :edge) :border-radius "5px" :padding "4px 8px"
                     :min-height "28px" :min-width "160px" :text-align "justify")
    (".kit-dropdown:hover" :border ,(%edge :hover-edge))
    (".kit-chevron" :color ,(%c :ink) :min-width "11px" :min-height "11px")

    (".kit-popover" :background-color ,(%c :paper) :border ,(%edge :menu-edge)
                    :border-radius "5px" :padding "4px" :box-shadow ,+popup-depth+)
    (".kit-option" :padding "5px 10px" :min-height "26px" :border-radius "4px"
                   :text-align "left")
    (".kit-option:hover" :background-color ,(%c :candidate))
    (".kit-option.on" :background-color ,(%c :candidate))
    (".kit-option.on .kit-label" :color ,(%c :candidate-ink))
    (".kit-option.off .kit-label" :color ,(%c :disabled-ink))
    (".kit-option-check" :color ,(%c :ink) :min-width "11px" :min-height "11px")

    (".kit-range" :background-color ,(%c :track) :color ,(%c :control)
                  :thumb-size "15px" :track-size "5px"
                  :thumb-color ,(%c :button-top) :thumb-edge ,(%c :edge)
                  :min-width "180px" :min-height "22px")
    (".kit-range.off" :color ,(%c :disabled-ink) :thumb-color ,(%c :disabled))

    (".kit-rows" :background-color ,(%c :field) :border ,(%edge :menu-rule)
                 :border-radius "5px" :padding "3px")
    (".kit-sidebar .kit-rows" :background-color "transparent" :border "none" :padding "0")
    (".kit-row" :padding "6px 10px" :min-height "29px" :border-radius "4px"
                :text-align "left")
    (".kit-row:hover" :background-color ,(%c :inset))
    (".kit-row.on" :background-color ,(%c :selection)
                   :border-left ,(%edge :marker 3))

    (".kit-attention" :background-color ,(%c :attention) :border-radius "5px"
                      :padding "8px 12px")
    (".kit-attention .kit-label" :color ,(%c :attention-ink))
    (".kit-attention-mark" :color ,(%c :attention-ink) :min-width "16px" :min-height "16px")
    (".kit-success" :background-color ,(%c :success) :border-radius "5px"
                    :padding "4px 10px")
    (".kit-success .kit-label" :color ,(%c :success-ink) :font-weight "bold")

    (".kit-shade" :background-color "#3533301f")
    (".kit-sheet" :background-color ,(%c :paper) :border ,(%edge :menu-edge)
                  :border-radius "0 0 7px 7px" :padding "18px"
                  :min-width "320px" :box-shadow ,+popup-depth+ :margin "0 40px 40px 40px")
    (".kit-sheet-question" :font-size ,(px 13) :font-weight "bold")

    (".confirm" :background-color ,(%c :paper) :border-radius "7px"
                :border ,(%edge :menu-edge) :padding "18px" :min-width "300px"
                :box-shadow ,+popup-depth+ :margin "16px")
    (".confirm-question" :font-size ,(px 13) :font-weight "bold")
    (".confirm-no" :background-image ,(gradient :button-top :button-bottom)
                   :border ,(%edge :edge) :border-radius "13px" :padding "5px 18px"
                   :min-height "26px" :font-family "Nunito SemiBold")
    (".confirm-yes" :background-image ,(gradient :primary-top :primary-bottom)
                    :border ,(%edge :primary-edge) :border-radius "13px"
                    :padding "5px 18px" :min-height "26px")
    (".confirm-yes *" :color ,(%c :primary-ink) :font-weight "bold")

    (".read" :background-color ,(%c :paper) :border-radius "7px" :padding "14px"
             :margin "120px 320px" :box-shadow ,+popup-depth+ :border ,(%edge :menu-edge))
    (".read-prompt" :font-weight "bold" :padding "0 8px 0 0")
    (".read-caret" :background-color ,(%c :ink) :min-width "1px" :min-height ,(px 15))
    (".read-line" :padding "0 0 8px 0")
    (".read-choice" :text-align "left")
    (".read-row" :padding "5px 8px" :border-radius "4px")
    (".read-row.on" :background-color ,(%c :selection))
    (".read-count" :color ,(%c :muted) :font-size ,(px 10) :padding "6px 0 0 0")

    (".menu" :background-color ,(%c :paper) :border-radius "0 0 7px 7px"
             :border ,(%edge :menu-edge) :padding "5px 4px" :min-width "210px"
             :box-shadow ,+popup-depth+ :margin "0 16px 16px 16px")
    (".menu-item" :padding "5px 12px" :min-height "26px" :border-radius "4px"
                  :text-align "left")
    (".menu-item:hover" :background-color ,(%c :candidate))
    (".menu-item.on" :background-color ,(%c :candidate))
    (".menu-item.off .menu-label" :color ,(%c :disabled-ink))
    (".menu-separator" :color ,(%c :menu-rule) :min-height "9px" :margin "0 8px")))

(defun %sheet ()
  (when (member (ui:active) '(:harbor :harbor-contrast))
    (mapcar (lambda (rule) (list (first rule) (rest rule))) (%rules))))

(ui:put-sheet 'kit #'%sheet)
