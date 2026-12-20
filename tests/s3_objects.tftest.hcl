mock_provider "aws" {}

run "uploads_files_with_expected_content_types" {
  command = plan

  variables {
    bucket_id  = "test-bucket"
    source_dir = "tests/fixtures/site"
  }

  assert {
    condition     = aws_s3_object.web["index.html"].content_type == "text/html"
    error_message = "Expected index.html to have content_type text/html."
  }

  assert {
    condition     = aws_s3_object.web["nested/photo.JPG"].content_type == "image/jpeg"
    error_message = "Expected .JPG extensions to be matched case-insensitively as image/jpeg."
  }

  assert {
    condition     = aws_s3_object.web["nested/app.js"].content_type == "text/javascript"
    error_message = "Expected js files to have content_type text/javascript."
  }

  assert {
    condition     = aws_s3_object.web["config.yaml"].content_type == "application/yaml"
    error_message = "Expected yaml files to have content_type application/yaml."
  }

  assert {
    condition     = aws_s3_object.web["code.ts"].content_type == "text/typescript"
    error_message = "Expected ts files to have content_type text/typescript."
  }

  assert {
    condition     = length(aws_s3_object.web) == 6
    error_message = "Expected all six fixture files to be uploaded."
  }
}

run "applies_key_prefix_and_exclude_patterns" {
  command = plan

  variables {
    bucket_id        = "test-bucket"
    source_dir       = "tests/fixtures/site"
    key_prefix       = "/assets/"
    exclude_patterns = ["**/*.map", "nested/app.js"]
  }

  assert {
    condition     = aws_s3_object.web["index.html"].key == "assets/index.html"
    error_message = "Expected key_prefix to be normalized and prepended to the object key."
  }

  assert {
    condition     = aws_s3_object.web["nested/photo.JPG"].key == "assets/nested/photo.JPG"
    error_message = "Expected nested object keys to include the key prefix."
  }

  assert {
    condition     = !contains(keys(aws_s3_object.web), "bundle.js.map")
    error_message = "Expected glob exclude pattern to remove bundle.js.map."
  }

  assert {
    condition     = !contains(keys(aws_s3_object.web), "nested/app.js")
    error_message = "Expected exact exclude pattern to remove nested/app.js."
  }

  assert {
    condition     = length(aws_s3_object.web) == 4
    error_message = "Expected excluded files to be omitted from the upload."
  }
}

run "merges_custom_mime_types_case_insensitively" {
  command = plan

  variables {
    bucket_id  = "test-bucket"
    source_dir = "tests/fixtures/overrides"
    mime_types = {
      HTACCESS = "text/plain"
      html     = "text/x-custom"
    }
  }

  assert {
    condition     = aws_s3_object.web[".htaccess"].content_type == "text/plain"
    error_message = "Expected custom MIME type to support dotfiles and uppercase override keys."
  }

  assert {
    condition     = aws_s3_object.web["page.HTML"].content_type == "text/x-custom"
    error_message = "Expected custom MIME type to override the built-in mapping case-insensitively."
  }
}

run "rejects_unknown_extensions" {
  command = plan

  variables {
    bucket_id  = "test-bucket"
    source_dir = "tests/fixtures/unknown"
  }

  expect_failures = [aws_s3_object.web]
}

run "rejects_invalid_custom_mime_type_keys" {
  command = plan

  variables {
    bucket_id  = "test-bucket"
    source_dir = "tests/fixtures/site"
    mime_types = {
      ".html" = "text/html"
    }
  }

  expect_failures = [var.mime_types]
}
