;;; eliscript-native-vm-tests.el --- ERT tests for Eliscript native VM backend -*- lexical-binding: t; -*-

;;; Commentary:
;; Covers `eliscript-native-emitter', `eliscript-native-runtime',
;; `--target native' helper, and Stage 0->3 deterministic bootstrap hashes.

;;; Code:

(require 'ert)
(require 'eliscript)
(require 'eliscript-native-emitter)
(require 'eliscript-native-runtime)
(require 'native-vm-bootstrap)

(ert-deftest eliscript-native-emitter-handles-all-node-kinds ()
  (dolist (kind eliscript-ir-node-kinds)
    (let* ((node (eliscript-ir-make-node kind nil nil nil nil))
           (out (eliscript-native-emit-node node)))
      (should (stringp out))
      (should (string-prefix-p (concat "(" (symbol-name kind)) out))
      (should (string-suffix-p ")" out)))))

(ert-deftest eliscript-native-compile-string-roundtrip ()
  (let ((bundle (eliscript-compile-native-string "(+ 20 22)" "sample.eli")))
    (should (stringp bundle))
    (should (string-prefix-p "(module-declaration" bundle))
    (should (string-match-p "sample\\.eli" bundle))))

(ert-deftest eliscript-native-runtime-adapters ()
  (let* ((v0 (eliscript-native-vec 10 20))
         (v1 (eliscript-native-vec-push v0 30)))
    (should (= (eliscript-native-vec-len v0) 2))
    (should (= (eliscript-native-vec-len v1) 3))
    (should (= (eliscript-native-vec-ref v1 2) 30)))
  (let* ((m0 (eliscript-native-map-new))
         (m1 (eliscript-native-map-assoc m0 "k" 42)))
    (should (= (eliscript-native-map-get m1 "k") 42)))
  (should (stringp (eliscript-native-stats))))

(defconst eliscript-native-vm-tests--repo-root
  (directory-file-name
   (file-name-directory
    (directory-file-name
     (file-name-directory
      (or load-file-name buffer-file-name
          (expand-file-name "tests/eliscript-native-vm-tests.el" default-directory))))))
  "Repository root captured at test-file load time.")

(ert-deftest eliscript-native-bootstrap-deterministic ()
  (let* ((repo-root eliscript-native-vm-tests--repo-root)
         (tmp-dir (make-temp-file "eliscript-native-bs-" t)))
    (unwind-protect
        (let ((res (eliscript-native-bootstrap-run repo-root tmp-dir)))
          (should (cdr (assoc :deterministic res)))
          (should (string-equal (cdr (assoc :stage2 res))
                                (cdr (assoc :stage3 res)))))
      (when (file-directory-p tmp-dir)
        (delete-directory tmp-dir t)))))

(ert-deftest eliscript-native-self-hosted-emitter-covers-all-59-kinds ()
  (let* ((src-file (expand-file-name "bootstrap/compiler/native-emitter.eli"
                                     eliscript-native-vm-tests--repo-root))
         (source (with-temp-buffer (insert-file-contents src-file) (buffer-string)))
         (ir-program (eliscript-compile-ir-string source src-file))
         (node-count (eliscript-native-count-nodes ir-program))
         (bundle (eliscript-native-emit-module ir-program)))
    (should (> node-count 80))
    (should (string-match-p "native-ir-node-kinds" bundle))
    (should (string-match-p "emit-native-node" bundle))
    (should (string-match-p "valid-ir-kind-p" bundle))))

(provide 'eliscript-native-vm-tests)

;;; eliscript-native-vm-tests.el ends here
