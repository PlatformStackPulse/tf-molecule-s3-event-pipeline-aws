# tf-molecule-s3-event-pipeline-aws
# Composes: S3 Bucket + Public Access Block + Encryption + Versioning + Policy + Notification + Lifecycle (opt)
# Purpose: S3 data landing zone with event-driven triggers for ETL, media processing, or data pipelines

# --- Core: S3 Bucket ---
module "bucket" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-aws.git?ref=v1.0.4"
  context = module.this.context

  force_destroy = var.force_destroy
}

# --- Security: Public Access Block (always block — pipeline buckets are never public) ---
module "public_access_block" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-public-access-block-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id               = module.bucket.bucket_id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true

  depends_on = [module.bucket]
}

# --- Security: Encryption ---
module "encryption" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-encryption-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id          = module.bucket.bucket_id
  sse_algorithm      = var.sse_algorithm
  kms_master_key_id  = var.kms_key_id
  bucket_key_enabled = var.bucket_key_enabled

  depends_on = [module.bucket]
}

# --- Data Lineage: Versioning (always — enables reprocessing of source data) ---
module "versioning" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-versioning-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id         = module.bucket.bucket_id
  versioning_status = var.versioning_status

  depends_on = [module.bucket]
}

# --- Access Control: Bucket Policy ---
module "policy" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-policy-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id = module.bucket.bucket_id
  policy    = var.bucket_policy

  depends_on = [module.bucket]
}

# --- Event Triggers: Notifications (always — this is the molecule's core purpose) ---
module "notification" {
  source  = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-notification-aws.git?ref=v1.1.0"
  context = module.this.context

  bucket_id            = module.bucket.bucket_id
  lambda_notifications = var.lambda_notifications
  sns_notifications    = var.sns_notifications
  sqs_notifications    = var.sqs_notifications

  depends_on = [module.bucket]
}

# --- Data Management: Lifecycle (optional — archive/expire processed data) ---
module "lifecycle_configuration" {
  source = "git::https://github.com/PlatformStackPulse/tf-atom-s3-bucket-lifecycle-configuration-aws.git?ref=v1.1.1"
  count  = var.enable_lifecycle ? 1 : 0

  context         = module.this.context
  bucket_id       = module.bucket.bucket_id
  lifecycle_rules = var.lifecycle_rules

  depends_on = [module.bucket]
}
