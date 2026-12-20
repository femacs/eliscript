;;; eliscript-native-emitter.el --- Emit Eliscript IR as native VM S-expression bundles -*- lexical-binding: t; -*-

;;; Commentary:
;; Exhaustively lowers all `eliscript-ir-node-kinds' into canonical
;; S-expression bundles consumed directly by the unified Rust VM backend.

;;; Code:

(require 'eliscript-ir)

(defun eliscript-native--escape-string (text)
  "Escape TEXT as a double-quoted S-expression string literal."
  (let ((out "\"")
        (len (length text))
        (i 0))
    (while (< i len)
      (let ((ch (aref text i)))
        (setq out
              (concat out
                      (cond
                       ((= ch ?\\) "\\\\")
                       ((= ch ?\") "\\\"")
                       ((= ch ?\n) "\\n")
                       ((= ch ?\r) "\\r")
                       ((= ch ?\t) "\\t")
                       (t (char-to-string ch))))))
      (setq i (1+ i)))
    (concat out "\"")))

(defun eliscript-native--format-value (value)
  "Format IR literal VALUE into an S-expression token."
  (cond
   ((null value) "nil")
   ((eq value t) "t")
   ((integerp value) (number-to-string value))
   ((floatp value) (format "%s" value))
   ((stringp value) (eliscript-native--escape-string value))
   ((symbolp value) (symbol-name value))
   (t (eliscript-native--escape-string (format "%S" value)))))

(defun eliscript-native--format-props (props)
  "Format plist PROPS into `:prop KEY VAL' S-expression clauses."
  (let ((cursor props)
        (chunks nil))
    (while cursor
      (let ((k (car cursor))
            (v (cadr cursor)))
        (when (and k (not (eq k :span)))
          (let ((kname (if (keywordp k)
                           (substring (symbol-name k) 1)
                         (format "%s" k))))
            (push (format " :prop %s %s"
                          (eliscript-native--escape-string kname)
                          (eliscript-native--escape-string (format "%s" v)))
                  chunks))))
      (setq cursor (cddr cursor)))
    (apply #'concat (nreverse chunks))))

(defun eliscript-native-emit-node (node)
  "Emit a single `eliscript-ir-node' NODE as a canonical S-expression string."
  (unless (eliscript-ir-node-p node)
    (error "Expected eliscript-ir-node: %S" node))
  (let* ((kind (eliscript-ir-node-kind node))
         (value (eliscript-ir-node-value node))
         (children (eliscript-ir-node-children node))
         (props (eliscript-ir-node-properties node)))
    (unless (memq kind eliscript-ir-node-kinds)
      (error "Unknown Eliscript IR node kind: %S" kind))
    (let ((parts (list (format "(%s" (symbol-name kind)))))
      (when (or value (plist-member props :has-value))
        (push (format " :val %s" (eliscript-native--format-value value)) parts))
      (let ((prop-str (eliscript-native--format-props props)))
        (when (> (length prop-str) 0)
          (push prop-str parts)))
      (dolist (child children)
        (push (concat " " (eliscript-native-emit-node child)) parts))
      (push ")" parts)
      (apply #'concat (nreverse parts)))))

(defun eliscript-native-count-nodes (program)
  "Return the total count of IR nodes in PROGRAM."
  (let ((count 0))
    (eliscript-ir-walk program (lambda (_node) (setq count (1+ count))))
    count))

(defun eliscript-native-emit-module (program)
  "Emit an `eliscript-ir-program' PROGRAM as a native VM S-expression bundle."
  (unless (eliscript-ir-program-p program)
    (error "Expected eliscript-ir-program: %S" program))
  (let ((body (eliscript-ir-program-body program))
        (file (or (eliscript-ir-program-filename program) "<module>")))
    (concat "(module-declaration :prop \"file\" "
            (eliscript-native--escape-string file)
            (mapconcat (lambda (node)
                         (concat " " (eliscript-native-emit-node node)))
                       body "")
            ")\n")))

(provide 'eliscript-native-emitter)

;;; eliscript-native-emitter.el ends here
