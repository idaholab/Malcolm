# Malcolm

![](./docs/images/logo/Malcolm_outline_banner_dark.png)

Malcolm is a powerful network traffic analysis tool suite designed with the following goals in mind:

* **Easy to use** – Malcolm accepts network traffic data in the form of full packet capture (PCAP) files, Zeek logs, and Suricata alerts. These artifacts can be uploaded via a simple browser-based interface or passively captured live and forwarded to Malcolm using lightweight forwarders. In either case, the data is automatically normalized, enriched, and correlated for analysis.
* **Powerful traffic analysis** – Visibility into network communications is provided through two intuitive interfaces: OpenSearch Dashboards, a flexible data visualization plugin with dozens of prebuilt dashboards providing an at-a-glance overview of network protocols; and Arkime, a powerful tool for finding and identifying the network sessions comprising suspected security incidents. Arkime's [Cont3xt](docs/arkime.md#ArkimeCont3xt) adds intelligence lookups for indicators such as IP addresses, domains and file hashes, and [Parliament](docs/arkime.md#ArkimeParliament) monitors the health of Arkime clusters.
* **Streamlined deployment** – Malcolm operates as a cluster of software containers – isolated sandboxes that each serve a dedicated function of the system. This container-based deployment model, combined with a few simple scripts for setup and run-time management, makes Malcolm suitable to be deployed quickly across a variety of platforms and use cases; whether it be for long-term deployment on a Linux server in a security operations center (SOC) or for incident response on a MacBook for an individual engagement.
* **Secure communications** – All communications with Malcolm, both from the user interface and from remote log forwarders, are secured with industry standard encryption protocols.
* **Permissive license** – Malcolm is comprised of several widely used open-source tools, making it an attractive alternative to security solutions requiring paid licenses.
* **Expanding control systems visibility** – While Malcolm is great for general-purpose network traffic analysis, its creators see a particular need in the community for tools providing insight into protocols used in industrial control systems (ICS) environments. Ongoing Malcolm development will aim to provide additional parsers for common ICS protocols.

Although all the open-source tools that make up Malcolm are already available and in general use, Malcolm provides a framework of interconnectivity that makes it greater than the sum of its parts.

In short, Malcolm provides an easily deployable traffic analysis tool suite for network security monitoring.

## <a name="WhatsNew"></a>What's new

### Upgrade notes

* **Arkime 7.0.0-rc3** – The Arkime image is now built from the [7.0.0-rc3](https://github.com/arkime/arkime/releases/tag/v7.0.0-rc3) release candidate, which is a prerelease. Malcolm upgrades an existing Arkime 6 database automatically the first time the new image starts, so **back up your OpenSearch data first** (see Arkime's [upgrade instructions](https://arkime.com/faq#how_do_i_upgrade_to_arkime_7)). Arkime 7 also changes some defaults that Malcolm doesn't override: every parser now loads (including `arp`), and unknown and corrupt packets are saved as sessions. Arkime 7.0.0-rc3 adds detections (rules, Sigma, Lua, Python and YARA), some of which are on by default and tell internal hosts from the internet with Arkime's `$internal` shortcut, and a database upgrade that removes the `featherprint_alerts` index. Read the release notes for [rc2](https://github.com/arkime/arkime/releases/tag/v7.0.0-rc2) and [rc3](https://github.com/arkime/arkime/releases/tag/v7.0.0-rc3) for the full list. If Malcolm uses a remote OpenSearch or Elasticsearch cluster, its account also needs access to the new `arkime_sids_v50` index (see [Permissions for Arkime 7](docs/opensearch-instances.md#OpenSearchArkimePermissions)).
* **Local WISE settings stay out of images** – `arkime/etc/wise.ini`, which can hold API keys, is no longer copied into the Arkime image. Rebuild any image built from a configured checkout before sharing it.
* **Passwords for remote data stores** – Passwords containing special characters such as `/`, `&` or `\` now work for Dashboards and Logstash. **Don't use double quotes (`"`)** in these passwords, as Malcolm doesn't handle them reliably (see [Authentication and authorization for remote data store clusters](docs/opensearch-instances.md#OpenSearchAuth)).

### New and improved

* **Cont3xt and Parliament** – The Arkime container image can also run [Cont3xt](docs/arkime.md#ArkimeCont3xt) or [Parliament](docs/arkime.md#ArkimeParliament), selected by the argument passed to it (see [Running Cont3xt and Parliament](docs/arkime.md#ArkimeAppsDeployment)). Malcolm's `docker-compose.yml` includes both, at `/cont3xt/` and `/parliament/`. The [Malcolm Helm chart](docs/kubernetes.md#Kubernetes) doesn't deploy them yet, so they aren't available in Kubernetes deployments.
* **Arkime configuration includes** – Set `ARKIME_INCLUDES` in `arkime.env` to have Arkime load additional settings on top of the `config.ini` Malcolm generates (see [Environment variable files](docs/malcolm-config.md#MalcolmConfigEnvVars)).
* **Remote clusters with dedicated nodes** – Index shard settings now count only data nodes, so dedicated cluster manager and coordinating nodes no longer leave new indices with unassigned shards (see [OpenSearch and Elasticsearch instances](docs/opensearch-instances.md#OpenSearchInstance)).
* **OpenSearch security setup on Kubernetes** – The setup script now connects to OpenSearch over `localhost`, so it no longer depends on the pod already being ready.

### Building from source

* **Application versions in one place** – The versions of the applications and tools built into the container images are now set in [`versions.env`](versions.env) (see [Changing application versions](docs/development.md#BuildVersions)).
* **Build errors are reported** – `./scripts/build.sh` now stops with an error when an image build fails or Docker Buildx is missing. The Arkime image build also fails if its IANA or Wireshark data files can't be downloaded (see [Building from source](docs/development.md#Build)).
* **Building without credentials** – `./scripts/build.sh` no longer needs a GitHub token or a MaxMind license key. Without MaxMind credentials, the images are built without the GeoIP databases (see [Building from source](docs/development.md#Build)).
* **Image build fixes** – The PostgreSQL and Zeek images build again after changes upstream.

## Documentation

See the [**Malcolm documentation**](docs/README.md). To get Malcolm running, start with the [quick start](docs/quickstart.md#QuickStart). To contribute, see the [contributor guide](docs/contributing-guide.md), and to report a security vulnerability, see the [security policy](SECURITY.md).

## Share your feedback

You can help steer Malcolm's development by sharing your ideas and feedback. Please take a few minutes to complete [this survey ↪](https://forms.gle/JYt9QwA5C4SYX8My6) (hosted on Google Forms) so we can understand the members of the Malcolm community and their use cases for this tool.

## <a name="Footer"></a>Copyright and License

Malcolm is Copyright 2026 Battelle Energy Alliance, LLC.

Malcolm is licensed under the Apache License, version 2.0. See `LICENSE.txt` for the terms of its release.

## <a name="Contact"></a>Contact information of author(s):

[malcolm@inl.gov](mailto:malcolm@inl.gov?subject=Malcolm)
