import {
  MarketingPage,
  PageCta,
  PageHero,
} from "@/components/layout/marketing-page";
import { BenchmarkDashboard } from "@/components/benchmarks/benchmark-dashboard";
import { JsonLdScript } from "@/components/seo/json-ld";
import { breadcrumbJsonLd, createMetadata } from "@/lib/seo";

export const metadata = createMetadata({
  title: "Benchmarks",
  description:
    "Detailed Koko browser runtime benchmark dashboard with latency, memory, CPU, network, DOM, and content-parity signals.",
  path: "/benchmarks",
  keywords: [
    "browser benchmarks",
    "headless browser performance",
    "Koko vs Chromium",
    "RSS per session",
    "navigation latency",
  ],
});

export default function BenchmarksPage() {
  return (
    <MarketingPage>
      <JsonLdScript
        data={breadcrumbJsonLd([
          { name: "Home", path: "/" },
          { name: "Benchmarks", path: "/benchmarks" },
        ])}
      />
      <PageHero
        eyebrow="// BENCHMARK CONTROL ROOM"
        title={
          <>
            See the whole
            <br />
            runtime profile.
          </>
        }
        description="Latency is only one signal. Explore p50/p95/p99, CPU, process and thread counts, RSS per session, response timing, DOM size, and output parity for the latest Koko-vs-Chromium runs."
      />
      <BenchmarkDashboard />
      <PageCta
        title="Reproduce or extend the run"
        description="The dashboard is a snapshot of benchmark artifacts generated in koko-core. Clone the repository to run deterministic fixtures or add another live-site workload."
        primaryHref="https://github.com/ivanUri/koko-core/tree/main/bench"
        primaryLabel="Open benchmark harness"
        primaryExternal
        secondaryHref="https://github.com/ivanUri/koko-core/tree/main/bench-results"
        secondaryLabel="View raw results"
        secondaryExternal
      />
    </MarketingPage>
  );
}
