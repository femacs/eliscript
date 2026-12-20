;;; eliscript-native-runtime.el --- Native VM runtime bridge for Eliscript -*- lexical-binding: t; -*-

;;; Commentary:
;; Detects `poly-*' subrs provided by the unified FEmacs polyglot VM and offers
;; pure-Elisp fallbacks for portable host verification.

;;; Code:

(require 'cl-lib)

(declare-function poly-eval-eli-ir "subr" (bundle))
(declare-function poly-engine-mode "subr" (&optional mode))
(declare-function poly-pvec-new "subr" (&rest args))
(declare-function poly-pvec-push "subr" (pvec val))
(declare-function poly-pvec-ref "subr" (pvec index))
(declare-function poly-pvec-len "subr" (pvec))
(declare-function poly-phamt-new "subr" ())
(declare-function poly-phamt-assoc "subr" (map key val))
(declare-function poly-phamt-get "subr" (map key))
(declare-function poly-phamt-len "subr" (map))
(declare-function poly-stats "subr" ())

(defun eliscript-native-vm-available-p ()
  "Return non-nil when the host exposes unified `poly-*' VM subrs."
  (and (fboundp 'poly-eval-eli-ir)
       (fboundp 'poly-pvec-new)
       (fboundp 'poly-phamt-new)))

(defun eliscript-native-engine-mode (&optional mode)
  "Return or set the active native VM engine MODE."
  (if (fboundp 'poly-engine-mode)
      (poly-engine-mode mode)
    (or mode "elisp-fallback")))

(defun eliscript-native-eval-bundle (bundle)
  "Evaluate a canonical Eliscript native IR BUNDLE string.
Uses `poly-eval-eli-ir' when available, otherwise parses and returns the form."
  (if (fboundp 'poly-eval-eli-ir)
      (poly-eval-eli-ir bundle)
    (car (read-from-string bundle))))

(defun eliscript-native-vec (&rest items)
  "Construct a persistent vector from ITEMS."
  (if (fboundp 'poly-pvec-new)
      (apply #'poly-pvec-new items)
    (vconcat items)))

(defun eliscript-native-vec-push (vec item)
  "Return a new persistent vector with ITEM appended to VEC."
  (if (fboundp 'poly-pvec-push)
      (poly-pvec-push vec item)
    (vconcat vec (list item))))

(defun eliscript-native-vec-ref (vec index)
  "Read element at INDEX from persistent vector VEC."
  (if (fboundp 'poly-pvec-ref)
      (poly-pvec-ref vec index)
    (and (>= index 0) (< index (length vec)) (aref vec index))))

(defun eliscript-native-vec-len (vec)
  "Return the length of persistent vector VEC."
  (if (fboundp 'poly-pvec-len)
      (poly-pvec-len vec)
    (length vec)))

(defun eliscript-native-map-new ()
  "Construct an empty persistent map."
  (if (fboundp 'poly-phamt-new)
      (poly-phamt-new)
    nil))

(defun eliscript-native-map-assoc (map key value)
  "Return a new persistent map with KEY mapped to VALUE in MAP."
  (if (fboundp 'poly-phamt-assoc)
      (poly-phamt-assoc map key value)
    (cons (cons key value)
          (cl-remove-if (lambda (pair) (equal (car pair) key)) map))))

(defun eliscript-native-map-get (map key)
  "Look up KEY in persistent map MAP."
  (if (fboundp 'poly-phamt-get)
      (poly-phamt-get map key)
    (cdr (assoc key map))))

(defun eliscript-native-stats ()
  "Return native engine telemetry JSON string when supported."
  (if (fboundp 'poly-stats)
      (poly-stats)
    "{\"mode\":\"elisp-fallback\"}"))

(provide 'eliscript-native-runtime)

;;; eliscript-native-runtime.el ends here
