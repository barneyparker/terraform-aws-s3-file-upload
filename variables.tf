variable "bucket_id" {
  type        = string
  description = "The Id of the S3 bucket to upload files to."
}

variable "source_dir" {
  type        = string
  description = "The directory containing the files to upload. Use an absolute path or build it from path.module in the calling configuration."
}

variable "key_prefix" {
  type        = string
  description = "Optional prefix to prepend to every uploaded S3 object key. Leading and trailing slashes are normalized."
  default     = ""
}

variable "exclude_patterns" {
  type        = list(string)
  description = "Glob patterns, relative to source_dir, of files to exclude from the upload. Uses the same pattern syntax as Terraform's fileset function."
  default     = []
}

variable "mime_types" {
  type        = map(string)
  description = "Additional or overriding file-extension to MIME-type mappings. Keys are matched case-insensitively and take precedence over the built-in mappings."
  default     = {}

  validation {
    condition = alltrue([
      for extension, mime_type in var.mime_types :
      can(regex("^[A-Za-z0-9][A-Za-z0-9+_-]*$", extension)) && length(trimspace(mime_type)) > 0
    ])
    error_message = "Each mime_types key must be a non-empty file extension without a leading dot, and each value must be a non-empty MIME type string."
  }
}
