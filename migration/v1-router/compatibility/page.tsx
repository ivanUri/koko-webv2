import { MarketingPage, PageHero } from "@/components/layout/marketing-page";
import { CompatibilityDashboard } from "@/components/compatibility/compatibility-dashboard";
import { createMetadata } from "@/lib/seo";
export const metadata = createMetadata({title:"WebIDL Compatibility",description:"Explore Koko Runtime SPA Core Web API coverage, missing interfaces and implementation evidence.",path:"/compatibility"});
export default function CompatibilityPage(){
 return <MarketingPage><PageHero eyebrow="// WEB PLATFORM COMPATIBILITY" title="WebIDL compatibility" description="Explore the actual Koko API inventory, inspect missing members and distinguish source presence from verified runtime behavior."/><CompatibilityDashboard/></MarketingPage>;
}
