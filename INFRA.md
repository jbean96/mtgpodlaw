# Infrastructure

`mtgpodlaw.com` is a static page served from a private S3 bucket through CloudFront. Everything was created by hand with the AWS CLI on 2026-12-01 and is tagged `project=mtgpodlaw`, `managed-by=aws-cli`.

- **Account:** 282882183266 (aws-vault profile `admin-personal`)
- **Deploy:** `./deploy.sh`

## Resources

| Resource | Identifier | Notes |
|---|---|---|
| Route 53 hosted zone | `Z030269724GHMLY1GA3BY` | Registered at GoDaddy, nameservers point here |
| ACM certificate (us-east-1) | `arn:aws:acm:us-east-1:282882183266:certificate/580fd6f5-bd21-447f-996a-4dbb926b0d39` | `mtgpodlaw.com` + `www.mtgpodlaw.com`, DNS-validated. Keep the two `_…` CNAMEs in the zone or auto-renewal fails |
| S3 bucket (us-west-2) | `mtgpodlaw-site-282882183266` | Public access blocked; readable only by the distribution |
| CloudFront origin access control | `E39WAGWAUT09EZ` (`mtgpodlaw-site-oac`) | |
| CloudFront function | `mtgpodlaw-www-redirect` | 301s `www.mtgpodlaw.com` to the apex |
| CloudFront distribution | `E2QXWOAJ5PUNCE` (`d2nslyuhxcq32n.cloudfront.net`) | Aliases `mtgpodlaw.com`, `www.mtgpodlaw.com`; managed `CachingOptimized` policy |
| Route 53 records | `A`/`AAAA` alias for apex and `www` | Point at the distribution |

## Moving to SST

This mirrors what `sst.aws.StaticSite` builds (private bucket, OAC, `no-cache` HTML), but SST creates its own bucket and distribution rather than adopting these. Migration is a side-by-side cutover:

1. Add the site without a domain and deploy. Check it on the `*.cloudfront.net` URL.

   ```ts
   new sst.aws.StaticSite("Site", { path: "." });
   ```

2. Remove `mtgpodlaw.com` and `www.mtgpodlaw.com` from the aliases of distribution `E2QXWOAJ5PUNCE`. A domain can only be on one distribution, so SST's deploy fails with `CNAMEAlreadyExists` until this is done. Expect a few minutes of downtime between this step and the next; [`AssociateAlias`](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/alternate-domain-names-move.html) can move aliases without downtime if that matters.

3. Add the domain, reusing the certificate and letting SST take over the DNS records:

   ```ts
   new sst.aws.StaticSite("Site", {
     path: ".",
     domain: {
       name: "mtgpodlaw.com",
       redirects: ["www.mtgpodlaw.com"],
       cert: "arn:aws:acm:us-east-1:282882183266:certificate/580fd6f5-bd21-447f-996a-4dbb926b0d39",
       dns: sst.aws.dns({ override: true }),
     },
   });
   ```

4. Once the site works through SST, delete the hand-made resources: the distribution (disable it first), the function, the origin access control and the bucket. Keep the hosted zone and the certificate.

References: [StaticSite](https://sst.dev/docs/component/aws/static-site), [AWS DNS adapter](https://sst.dev/docs/component/aws/dns), [Importing resources](https://sst.dev/docs/import-resources).
