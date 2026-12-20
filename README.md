# Terraform AWS S3 File Upload

This is a simple Terraform module that uploads files to an S3 bucket and sets their MIME types automatically.

## Usage

```hcl
# Create an S3 bucket
resource "aws_s3_bucket" "bucket" {}

# Upload a directory of files to the bucket
module "s3_file_upload" {
  source = "barneyparker/s3-file-upload/aws"

  bucket_id  = aws_s3_bucket.bucket.id
  source_dir = "${path.module}/files"

  key_prefix       = "assets/"
  exclude_patterns = ["**/*.map", ".DS_Store"]

  mime_types = {
    # Override the built-in text/typescript default for MPEG-2 transport streams
    ts = "video/mp2t"
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| bucket\_id | The Id of the S3 bucket to upload files to | `string` | n/a | yes |
| source\_dir | The directory containing the files to upload. Use an absolute path or build it from `path.module` in the calling configuration | `string` | n/a | yes |
| key\_prefix | Optional prefix to prepend to every uploaded S3 object key. Leading and trailing slashes are normalized | `string` | `""` | no |
| exclude\_patterns | Glob patterns, relative to `source_dir`, of files to exclude from the upload. Uses the same pattern syntax as Terraform's `fileset` function | `list(string)` | `[]` | no |
| mime\_types | Additional or overriding file-extension to MIME-type mappings. Keys are matched case-insensitively and take precedence over the built-in mappings | `map(string)` | `{}` | no |

## Outputs

None

## Behavior notes

- Files are selected with `fileset(source_dir, "**/*.*")`, so files must contain a dot in their name. Extensionless files such as `LICENSE` are not uploaded. Hidden files containing a dot (for example `.htaccess`) are included unless excluded with `exclude_patterns`.
- The MIME type is chosen from the last dot-separated extension segment, matched case-insensitively.
- An extension not present in the built-in map or in `mime_types` causes the plan/apply to fail. Add or override mappings with `mime_types` rather than relying on a fallback.
- File changes are detected with `source_hash = filemd5(...)`.

## Built-in MIME types

`mime-types.tf` is generated from [mime-db](https://github.com/jshttp/mime-db) v1.54.0. A small override table in `scripts/generate_mime_types.py` selects current standards and project defaults, including `ts = text/typescript`, `js = text/javascript`, `yaml`/`yml = application/yaml`, modern font types (`font/woff`, `font/woff2`, etc.), and `xml = application/xml`. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for license information.

## Development

The module requires Terraform >= 1.2.0 (for `lifecycle.precondition`) and the HashiCorp AWS provider >= 4.0.0 (for `aws_s3_object`). Running the Terraform test suite requires Terraform >= 1.7.0 (for `mock_provider`).

```sh
# Regenerate mime-types.tf from the pinned mime-db release (requires network)
python3 scripts/generate_mime_types.py

# Work offline using an existing mime-db db.json
python3 scripts/generate_mime_types.py --db /path/to/mime-db/db.json

# Validate the generated MIME map without network access
python3 scripts/validate_mime_types.py

# Check formatting and run tests (downloads the AWS provider on first init)
terraform fmt -check -recursive
terraform init
terraform test
```
