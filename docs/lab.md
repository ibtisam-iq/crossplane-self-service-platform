# The lab behind this project

Everything in this repository was built and tested on [iximiuz Labs](https://labs.iximiuz.com), a learning-by-doing platform created by [Ivan Velichko](https://github.com/iximiuz). It starts real Linux VMs in seconds, in the browser or from a terminal.

## What this project used

| Feature | What it made possible here |
|---|---|
| [VMs from your own image](https://labs.iximiuz.com/docs/custom-playgrounds/custom-rootfs) | The VM boots from an image I built, with Docker, `kubectl` and Helm already installed |
| [4 CPUs, 10 GB of memory, up to 100 GB of disk](https://labs.iximiuz.com/pricing) | Crossplane, two databases, KubeVirt, kcp, Argo CD and Prometheus run together on one machine |
| [Up to 24 hours per run](https://labs.iximiuz.com/pricing) | Long stages did not have to be rushed |
| [Persistent playgrounds](https://labs.iximiuz.com/docs/playgrounds/persistent-playgrounds) | The VM was stopped and started again during the four-day build, with the cluster still on its disk |
| [Up to 5 playgrounds at a time](https://labs.iximiuz.com/pricing) | The guide was tested on a second, empty VM while the first one kept running |

These are the limits of the paid plan in December 2026. The free plan has 2 CPUs, 4 GB of memory and one hour a day. That is enough to try the platform, but not to build this project.

## The VM image

The playground is public: [SilverStack Dev Machine](https://labs.iximiuz.com/playgrounds/SilverStack-dev-machine-e672bcf7). Its [source](https://github.com/ibtisam-iq/silver-stack/tree/main/iximiuz/rootfs/dev/machine) is on GitHub, and I wrote a [tutorial](https://labs.iximiuz.com/tutorials/build-custom-rootfs-image-for-microvm-playgrounds-d1d0eba9) about building such an image.

## One limit

The VM has no `/dev/kvm`, so virtual machines inside it run under software emulation ([D-26](decisions/03-tools.md#d-26-kubevirt-under-software-emulation)).

## Thank you

I have used iximiuz Labs since August 2025. Persistent playgrounds were added after I joined, and this project depends on them. Ivan builds and runs the platform [on his own](https://labs.iximiuz.com/about). Thank you, Ivan.
