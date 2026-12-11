# ProxySQL

[ProxySQL](https://proxysql.com) is a high-performance, protocol-aware proxy for
MySQL and PostgreSQL. It provides connection pooling and multiplexing,
read/write splitting, query routing, rewriting and caching, and failover-aware
backend management.

On Kubernetes, ProxySQL runs under the open-source ProxySQL operator
([`ProxySQL/proxysql-on-k8s`](https://github.com/ProxySQL/proxysql-on-k8s),
Apache-2.0), which reconciles `ProxySQLCluster` and `ProxySQLConfig` resources
(`proxysql.com/v1alpha1`) into ProxySQL StatefulSets.

## Availability

The ProxySQL operator is open source and runs ProxySQL on Kubernetes today.
Its **integration with OpenEverest is in development** and is not installable
from the hub yet, so this is a **gated** listing: the hub shows it for
discovery, without an install command. To follow the integration, or for
support and licensing, [contact ProxySQL](https://proxysql.com/contact-us/).

## Source

- Operator and Helm charts: https://github.com/ProxySQL/proxysql-on-k8s
- ProxySQL: https://github.com/sysown/proxysql
