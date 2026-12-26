#!/usr/bin/env python3

import json
import subprocess


def read(*args):
    return subprocess.check_output(args, text=True).strip()


if read("terraform", "state", "list"):
    raise SystemExit("Main Terraform state is not empty. Aborting.")

bucket = read(
    "terraform", "-chdir=bootstrap",
    "output", "-raw", "state_bucket_name"
)

if not bucket.startswith("iamyurkas-final-project-state-"):
    raise SystemExit("Unexpected bucket name. Aborting.")

data = json.loads(read(
    "aws", "s3api", "list-object-versions",
    "--bucket", bucket,
    "--output", "json"
))

objects = [
    {"Key": item["Key"], "VersionId": item["VersionId"]}
    for item in data.get("Versions", []) + data.get("DeleteMarkers", [])
]

allowed = {
    "final-project/terraform.tfstate",
    "final-project/terraform.tfstate.tflock"
}

if any(item["Key"] not in allowed for item in objects):
    raise SystemExit("Unexpected objects found. Aborting.")

for i in range(0, len(objects), 1000):
    result = json.loads(read(
        "aws", "s3api", "delete-objects",
        "--bucket", bucket,
        "--delete", json.dumps({
            "Objects": objects[i:i+1000]
        }),
        "--output", "json"
    ))

    if result.get("Errors"):
        raise SystemExit("S3 deletion failed.")

print(f"Removed {len(objects)} object versions and delete markers.")
