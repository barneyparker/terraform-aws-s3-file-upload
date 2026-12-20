locals {
  source_dir = trimsuffix(var.source_dir, "/")
  key_prefix = trim(var.key_prefix, "/")

  all_files = fileset(var.source_dir, "**/*.*")
  excluded_files = toset(flatten([
    for pattern in var.exclude_patterns : fileset(var.source_dir, pattern)
  ]))
  files = setsubtract(local.all_files, local.excluded_files)

  merged_mime_types = merge(
    tomap(local.mime_types),
    { for extension, mime_type in var.mime_types : lower(extension) => mime_type },
  )

  extensions = {
    for path in local.files :
    path => lower(element(split(".", path), length(split(".", path)) - 1))
  }
}

resource "aws_s3_object" "web" {
  for_each = local.files

  bucket       = var.bucket_id
  key          = local.key_prefix == "" ? each.key : "${local.key_prefix}/${each.key}"
  source       = "${local.source_dir}/${each.key}"
  content_type = try(local.merged_mime_types[local.extensions[each.key]], null)
  source_hash  = filemd5("${local.source_dir}/${each.key}")

  lifecycle {
    precondition {
      condition     = contains(keys(local.merged_mime_types), local.extensions[each.key])
      error_message = "No MIME type is defined for file \"${each.key}\" (extension \"${local.extensions[each.key]}\"). Add or override a mapping in the mime_types input."
    }
  }
}
