import { DiscoveryPage } from "@/components/layout/discovery-page";
import { discovery } from "@/lib/discovery";
import { createMetadata } from "@/lib/seo";

const content = discovery.observatory;
export const metadata = createMetadata({ title: content.title, description: content.description, path: content.path });

export default function Page() { return <DiscoveryPage content={content} />; }
