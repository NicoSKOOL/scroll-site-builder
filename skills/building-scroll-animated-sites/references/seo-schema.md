# SEO schema reference

Product and FAQPage JSON-LD templates. Both must validate in Google's Rich Results test before declaring the site ready.

## Product schema

Placed in `src/layouts/Layout.astro` frontmatter and injected via:

```astro
<script type="application/ld+json" set:html={JSON.stringify(productSchema)} />
```

Shape:

```javascript
const productSchema = {
  "@context": "https://schema.org/",
  "@type": "Product",
  "name": "{{BRAND_NAME}}",
  "alternateName": "{{BRAND_NAME}} {{CATEGORY_SUFFIX}}",
  "image": [
    "{{SITE_URL}}/images/hero-1.jpg",
    "{{SITE_URL}}/images/hero-2.jpg"
  ],
  "description": "{{BRAND_DESCRIPTION}} Longer second sentence with key specs and LSI terms.",
  "sku": "{{PRODUCT_SKU}}",
  "mpn": "{{PRODUCT_MPN}}",
  "brand":        { "@type": "Brand",        "name": "{{BRAND_PARENT}}" },
  "manufacturer": { "@type": "Organization", "name": "{{BRAND_PARENT}}" },
  "category": "{{PRODUCT_CATEGORY_PATH}}",
  "audience": {
    "@type": "PeopleAudience",
    "audienceType": "{{TARGET_AUDIENCE}}"
  },
  "offers": {
    "@type": "Offer",
    "url": "{{SITE_URL}}/#buy",
    "priceCurrency": "{{CURRENCY}}",
    "price": "{{PRODUCT_PRICE}}",
    "priceValidUntil": "{{PRICE_VALID_UNTIL}}",
    "availability": "https://schema.org/PreOrder",
    "itemCondition": "https://schema.org/NewCondition",
    "seller": { "@type": "Organization", "name": "{{BRAND_PARENT}}" },
    "shippingDetails": {
      "@type": "OfferShippingDetails",
      "shippingRate": { "@type": "MonetaryAmount", "value": "0", "currency": "{{CURRENCY}}" },
      "shippingDestination": { "@type": "DefinedRegion", "addressCountry": "{{SHIP_COUNTRY}}" }
    },
    "hasMerchantReturnPolicy": {
      "@type": "MerchantReturnPolicy",
      "applicableCountry": "{{SHIP_COUNTRY}}",
      "returnPolicyCategory": "https://schema.org/MerchantReturnFiniteReturnWindow",
      "merchantReturnDays": 30,
      "returnMethod": "https://schema.org/ReturnByMail",
      "returnFees": "https://schema.org/FreeReturn"
    }
  },
  "additionalProperty": [
    // 5-8 spec properties from the brand markdown, each:
    { "@type": "PropertyValue", "name": "{{SPEC_NAME}}", "value": "{{SPEC_VALUE}}" }
  ]
};
```

### Required fields for rich-results eligibility

- `name`, `image` (at least 1), `description`, `offers.price`, `offers.priceCurrency`, `offers.availability`
- Either `review`/`aggregateRating` OR `hasMerchantReturnPolicy` + `shippingDetails` (for non-reviewed products, the latter pair is the path)

## FAQPage schema

Placed in `src/components/FAQ.astro` frontmatter, right after the `faqs` array is defined, so the schema stays in sync with the visible Q&A:

```astro
---
const faqs = [
  { q: "…", a: "…" },
  // …
];

const faqSchema = {
  "@context": "https://schema.org",
  "@type": "FAQPage",
  "mainEntity": faqs.map((f) => ({
    "@type": "Question",
    "name": f.q,
    "acceptedAnswer": { "@type": "Answer", "text": f.a }
  }))
};
---
<script type="application/ld+json" set:html={JSON.stringify(faqSchema)} />
<section class="faq">…</section>
```

### Rules

- Minimum 3 questions, recommended 8–12.
- Each `acceptedAnswer.text` should be a complete sentence or two. HTML tags inside `text` must be escaped.
- Do not duplicate the FAQ content between the visible page and the schema: generate both from the same `faqs` array.

## Open Graph + Twitter (not JSON-LD, but ship together)

```astro
<meta property="og:type" content="product" />
<meta property="og:title" content={title} />
<meta property="og:description" content={description} />
<meta property="og:url" content={canonical} />
<meta property="og:image" content={siteUrl + "/images/hero-1.jpg"} />
<meta property="og:site_name" content="{{BRAND_NAME}}" />
<meta property="product:price:amount" content="{{PRODUCT_PRICE}}" />
<meta property="product:price:currency" content="{{CURRENCY}}" />

<meta name="twitter:card" content="summary_large_image" />
<meta name="twitter:title" content={title} />
<meta name="twitter:description" content={description} />
<meta name="twitter:image" content={siteUrl + "/images/hero-1.jpg"} />
```

## Validation

Before declaring done:

```bash
# Extract the JSON-LD from the built HTML and pretty-print it
python3 -c "
import re, json, sys
html = open('$PROJECT/dist/index.html').read()
for m in re.findall(r'<script type=\"application/ld\+json\">(.+?)</script>', html, re.S):
    print(json.dumps(json.loads(m), indent=2))
    print('---')
"
```

Then paste the output into <https://search.google.com/test/rich-results> to confirm eligibility.
