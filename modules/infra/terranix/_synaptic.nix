# Terranix module for the `synaptic` configuration: read-only access to the
# Cloudflare zone that hosts enerby.dev.
#
# Only data sources belong here. DNS records are managed declaratively with
# octoDNS (see `dns/`), so this configuration must not declare resources that
# mutate DNS. The Cloudflare provider reads its credentials from the
# environment (`CLOUDFLARE_API_TOKEN`); nothing is hardcoded.
{
  terraform.required_version = ">= 1.10";

  terraform.required_providers.cloudflare = {
    source = "cloudflare/cloudflare";
    version = "~> 5.0";
  };

  # Remote state on any S3-compatible store (Cloudflare R2, MinIO, AWS S3).
  # Option names follow the OpenTofu s3 backend documentation:
  # https://opentofu.org/docs/language/settings/backends/s3/
  #
  # `bucket` and `endpoints.s3` are placeholders (RFC 2606 `.invalid`):
  # replace them with the real bucket and endpoint when deploying.
  # `region = "auto"` and the `skip_*` flags target a non-AWS S3 API.
  # `use_lockfile = true` enables state locking through S3 conditional writes.
  #
  # Credentials are never stored here: the S3 backend reads
  # AWS_ACCESS_KEY_ID and AWS_SECRET_ACCESS_KEY from the deployment
  # environment, for example with
  # `sops exec-env <file> "tofu init"` or exported manually. They are not
  # yet managed by modules/system/secrets, and never committed to the repo.
  terraform.backend.s3 = {
    bucket = "synaptic-tfstate.invalid";
    key = "enerby.dev/synaptic.tfstate";
    region = "auto";
    endpoints.s3 = "https://s3.example.invalid";
    use_path_style = true;
    use_lockfile = true;
    skip_credentials_validation = true;
    skip_metadata_api_check = true;
    skip_requesting_account_id = true;
    skip_region_validation = true;
  };

  # Empty block: the API token comes from CLOUDFLARE_API_TOKEN.
  provider.cloudflare = { };

  # In provider v5 `name` is read-only on this data source: the zone is
  # looked up by name through `filter`.
  data.cloudflare_zone.enerby_dev = {
    filter.name = "enerby.dev";
  };
}
