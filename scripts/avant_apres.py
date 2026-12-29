#!/usr/bin/env python3
# avant_apres.py — TP09 : preuve "avant / apres" par simulation de politique.
# Rejoue, sans rien casser, les 3 actions dangereuses de dev-leaked avec
# iam:SimulatePrincipalPolicy, et dit pour chacune : allowed / denied.
# A lancer AVEC UN PROFIL ADMIN (par defaut), AVANT puis APRES la remediation.
#   python3 avant_apres.py
import os
import boto3

PREFIX = os.environ.get("PREFIX", "labo")


def main():
    sess = boto3.Session()
    iam = sess.client("iam")
    acct = sess.client("sts").get_caller_identity()["Account"]

    user_arn = f"arn:aws:iam::{acct}:user/{PREFIX}-dev-leaked"
    dev_policy = f"arn:aws:iam::{acct}:policy/{PREFIX}-dev-policy"
    ops_admin = f"arn:aws:iam::{acct}:user/{PREFIX}-ops-admin"
    ec2_role = f"arn:aws:iam::{acct}:role/{PREFIX}-ec2-admin-role"

    cas = [
        ("Famille A : iam:CreatePolicyVersion", "iam:CreatePolicyVersion", dev_policy),
        ("Famille B : iam:CreateAccessKey", "iam:CreateAccessKey", ops_admin),
        ("Famille C : iam:PassRole", "iam:PassRole", ec2_role),
    ]

    print(f"Simulation des droits de {PREFIX}-dev-leaked\n" + "-" * 48)
    for libelle, action, res in cas:
        r = iam.simulate_principal_policy(
            PolicySourceArn=user_arn,
            ActionNames=[action],
            ResourceArns=[res],
        )
        decision = r["EvaluationResults"][0]["EvalDecision"]
        tag = "AUTORISE (faille ouverte)" if decision == "allowed" else "REFUSE (corrige)"
        print(f"{libelle:40s} -> {decision:12s} {tag}")
    print("-" * 48)
    print("Lance ce script AVANT la remediation (tout 'allowed') puis APRES (tout 'denied').")


if __name__ == "__main__":
    main()
