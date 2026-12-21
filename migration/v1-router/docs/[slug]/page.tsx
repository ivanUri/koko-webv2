import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { DocsLayout } from "@/components/docs/docs-layout";
import { DocsArticle } from "@/components/docs/docs-article";
import { JsonLdScript } from "@/components/seo/json-ld";
import { getAllDocSlugs, getCategoryForDoc, getDocBySlug } from "@/lib/docs";
import { breadcrumbJsonLd, createMetadata, techArticleJsonLd } from "@/lib/seo";

export const dynamicParams = false;

export function generateStaticParams() {
  return getAllDocSlugs().map((slug) => ({ slug }));
}

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const doc = getDocBySlug(slug);

  if (!doc) {
    return createMetadata({
      title: "Documentation not found",
      description: "No Koko documentation page for this URL.",
      path: `/docs/${slug}`,
      noIndex: true,
    });
  }

  const category = getCategoryForDoc(slug);

  return createMetadata({
    title: doc.title,
    description: doc.description,
    path: `/docs/${doc.slug}`,
    keywords: [
      doc.title,
      "Koko documentation",
      category?.title ?? "documentation",
      "browser automation",
    ],
  });
}

export default async function DocDetailPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}) {
  const { slug } = await params;
  const doc = getDocBySlug(slug);

  if (!doc) notFound();

  const breadcrumbs = [
    { name: "Home", path: "/" },
    { name: "Docs", path: "/docs" },
    { name: doc.title, path: `/docs/${doc.slug}` },
  ];

  return (
    <>
      <JsonLdScript
        data={[
          techArticleJsonLd({
            title: doc.title,
            description: doc.description,
            path: `/docs/${doc.slug}`,
          }),
          breadcrumbJsonLd(breadcrumbs),
        ]}
      />
      <DocsLayout title={doc.title} description={doc.description} activeSlug={doc.slug}>
        <DocsArticle doc={doc} />
      </DocsLayout>
    </>
  );
}