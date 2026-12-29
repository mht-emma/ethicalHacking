#!/usr/bin/env python3
# inventaire.py — TP05 : cartographie / inventaire du compte (boto3).
# Enumere IAM, S3 et le reseau, affiche un resume et ecrit inventaire.json.
# Usage : lancer avec un profil admin (ou ReadOnly/SecurityAudit).
#   python3 inventaire.py
# Depend de boto3 (dans le venv : source ~/projet-audit-cloud/.venv/bin/activate)

import json
import datetime
import boto3
from botocore.exceptions import ClientError

OUT = "inventaire.json"


def safe(fn, default):
    try:
        return fn()
    except ClientError as e:
        return {"_erreur": str(e), "_valeur": default}


def main():
    sess = boto3.Session()
    region = sess.region_name or "us-east-1"
    iam = sess.client("iam")
    s3 = sess.client("s3")
    ec2 = sess.client("ec2", region_name=region)
    sts = sess.client("sts")

    inv = {"genere_le": datetime.datetime.utcnow().isoformat() + "Z", "region": region}

    inv["identite"] = safe(lambda: sts.get_caller_identity(), {})

    # --- IAM -----------------------------------------------------------------
    inv["iam_users"] = safe(lambda: iam.list_users().get("Users", []), [])
    inv["iam_roles"] = safe(lambda: iam.list_roles().get("Roles", []), [])
    inv["iam_policies_locales"] = safe(
        lambda: iam.list_policies(Scope="Local").get("Policies", []), []
    )

    # --- S3 : buckets + exposition ------------------------------------------
    buckets = safe(lambda: s3.list_buckets().get("Buckets", []), [])
    inv["s3"] = []
    if isinstance(buckets, list):
        for b in buckets:
            name = b["Name"]
            item = {"nom": name}
            pab = safe(lambda: s3.get_public_access_block(Bucket=name), None)
            item["block_public_access"] = pab.get("PublicAccessBlockConfiguration") if isinstance(pab, dict) and "PublicAccessBlockConfiguration" in pab else pab
            item["policy"] = safe(lambda: s3.get_bucket_policy(Bucket=name).get("Policy"), None)
            inv["s3"].append(item)

    # --- Reseau --------------------------------------------------------------
    inv["security_groups"] = safe(
        lambda: ec2.describe_security_groups().get("SecurityGroups", []), []
    )
    inv["network_acls"] = safe(lambda: ec2.describe_network_acls().get("NetworkAcls", []), [])
    inv["instances"] = safe(lambda: ec2.describe_instances().get("Reservations", []), [])

    with open(OUT, "w") as f:
        json.dump(inv, f, indent=2, default=str)

    # --- Resume lisible ------------------------------------------------------
    print("=== Inventaire du compte ===")
    ident = inv["identite"]
    if isinstance(ident, dict):
        print("Compte   :", ident.get("Account"))
        print("Identite :", ident.get("Arn"))
    print("Region   :", region)
    print("Users IAM      :", len(inv["iam_users"]) if isinstance(inv["iam_users"], list) else "?")
    print("Roles IAM      :", len(inv["iam_roles"]) if isinstance(inv["iam_roles"], list) else "?")
    print("Policies locales:", len(inv["iam_policies_locales"]) if isinstance(inv["iam_policies_locales"], list) else "?")
    print("Buckets S3     :", len(inv["s3"]))
    for b in inv["s3"]:
        pab = b.get("block_public_access")
        expose = "PUBLIC (BPA off + policy)" if (b.get("policy") and isinstance(pab, dict) and not pab.get("BlockPublicPolicy", True)) else "prive/limite"
        print("   -", b["nom"], "->", expose)
    # Security groups ouverts a 0.0.0.0/0
    if isinstance(inv["security_groups"], list):
        for sg in inv["security_groups"]:
            for perm in sg.get("IpPermissions", []):
                for rng in perm.get("IpRanges", []):
                    if rng.get("CidrIp") == "0.0.0.0/0":
                        port = perm.get("FromPort", "tous")
                        print(f"   [!] SG {sg.get('GroupName')} : port {port} ouvert a 0.0.0.0/0")
    print(f"\nDetail complet ecrit dans {OUT}")


if __name__ == "__main__":
    main()
