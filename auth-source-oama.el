;;; auth-source-oama.el --- `auth-source' backend for oama  -*- lexical-binding: t; -*-

;; Copyright (C) 2026  Ossian Winter

;; Author: Ossian Winter <ossian@winter.vg>
;; Homepage: https://github.com/ossianwinter/auth-source-oama
;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1"))

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; This package provides an `auth-source' backend that calls out to
;; the command-line tool oama <https://github.com/pdobsan/oama>.
;;
;; Call `auth-source-oama-enable' to add the `oama' backend to `auth-sources'.
;;
;; `auth-source-oama-hosts' controls which hosts should be looked up via oama,
;; if you need more control look at `auth-source-oama-p'.

;;; Code:

(require 'auth-source)
(require 'cl-lib)

(defgroup auth-source-oama nil
  "Customizations for auth-source-oama."
  :group 'auth-source
  :tag "auth-source-oama"
  :prefix "oama-")

(defcustom auth-source-oama-executable "oama"
  "The executable auth-source-oama will use for lookups."
  :type 'string
  :group 'auth-source-oama)

(defcustom auth-source-oama-hosts
  '("pop.outlook.com"   "imap.outlook.com"   "smtp.outlook.com"   "smtp-mail.outlook.com"
    "pop.office365.com" "imap.office365.com" "smtp.office365.com" "smtp-mail.office365.com" "outlook.office365.com"
    "pop.gmail.com"     "imap.gmail.com"     "smtp.gmail.com")
  "Hosts to do lookups for."
  :type '(repeat string)
  :group 'auth-source-oama)

(defcustom auth-source-oama-p #'auth-source-oama--p
  "Predicate function used to decide whether to use oama for SPEC."
  :type 'function
  :group 'auth-source-oama)

(cl-defun auth-source-oama--p ( &rest spec
                                &key host
                                &allow-other-keys)
  "Return non-nil when HOST in SPEC matches `auth-source-oama-hosts'."
  (cl-intersection (ensure-list host)
                   auth-source-oama-hosts
                   :test #'equal))

(cl-defun auth-source-oama-search ( &rest spec
                                    &key user
                                    &allow-other-keys)
  "Return `auth-source' matches for USER when SPEC should use oama."
  (when (and user (apply auth-source-oama-p spec))
    (with-temp-buffer
      (when (zerop (call-process shell-file-name
                                 nil t nil
                                 shell-command-switch
                                 (format "%s access %s"
                                         auth-source-oama-executable
                                         (shell-quote-argument user))))
        (list (list :user user
                    :secret (string-trim (buffer-string))))))))

;;;###autoload
(defun auth-source-oama-enable ()
  "Add oama backend to `auth-sources'."
  (add-to-list 'auth-sources 'oama)
  (auth-source-forget-all-cached))

(defvar auth-source-oama-backend
  (auth-source-backend
   :source "."
   :type 'oama
   :search-function #'auth-source-oama-search)
  "Backend object used for oama entries in `auth-sources'.")

(defun auth-source-oama-backend-parse (entry)
  "Return `auth-source-oama-backend' when ENTRY is the symbol `oama'."
  (when (eq entry 'oama)
    (auth-source-backend-parse-parameters entry auth-source-oama-backend)))

(add-hook 'auth-source-backend-parser-functions #'auth-source-oama-backend-parse)

(provide 'auth-source-oama)
;;; auth-source-oama.el ends here
