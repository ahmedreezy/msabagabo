<script setup>
import { bidNotice } from '../data/bidNotice'
import { computed } from 'vue'
import { PhArrowRight, PhFileText } from '@phosphor-icons/vue'
import PageIntro from '../components/PageIntro.vue'
import { cmsContent, formatCmsDate } from '../stores/cmsContent'

const tenders = computed(() => cmsContent.updates.filter((update) =>
  /procurement|tender|bid/i.test(`${update.type} ${update.title} ${update.excerpt}`),
))
</script>

<template>
  <div>
    <PageIntro
      eyebrow="Procurement notices"
      title="Tenders"
      description="View current municipal procurement notices, bidding opportunities and supplier information."
    />

    <section class="bg-white py-16 sm:py-20 lg:py-24">
      <div class="site-container grid gap-10 lg:grid-cols-[0.68fr_1.32fr] lg:gap-20">
        <div>
          <p class="section-kicker">Work with the council</p>
          <h2 class="section-title mt-4">Procurement notices</h2>
          <p class="section-description">Always confirm submission requirements and deadlines in the official notice before preparing a bid.</p>
        </div>

        <div class="grid min-w-0 gap-4">
          <article id="bid-notice-2" class="scroll-mt-28 bg-canvas p-6 sm:p-8">
            <p class="content-meta">{{ bidNotice.category }} <span>/</span> {{ formatCmsDate(bidNotice.publishedDate) }}</p>
            <h3 class="mt-3 text-xl font-extrabold leading-tight">{{ bidNotice.title }}</h3>
            <p class="mt-3 break-words text-sm font-semibold">{{ bidNotice.referenceNumber }}</p>
            <p class="mt-3 text-sm leading-7">{{ bidNotice.summary }}</p>
            <p class="mt-3 text-sm leading-7">Deliver bids in person to the Municipal Council’s {{ bidNotice.department }} by <strong>{{ bidNotice.deadline }}</strong>.</p>
            <a class="text-link mt-5" :href="bidNotice.url" :download="bidNotice.fileName">Download bid notice ({{ bidNotice.format }}) <PhArrowRight :size="16" weight="bold" /></a>
          </article>
          <article v-for="tender in tenders" :key="tender.title" class="bg-canvas p-6 sm:p-8">
            <div class="flex items-start gap-4">
              <span class="grid h-12 w-12 shrink-0 place-items-center bg-sage-100 text-civic-800"><PhFileText :size="23" /></span>
              <div class="min-w-0">
                <p class="content-meta">{{ tender.type }} <span>/</span> {{ formatCmsDate(tender.date) }}</p>
                <h3 class="mt-3 text-xl font-extrabold leading-tight tracking-[-0.03em]">{{ tender.title }}</h3>
                <p class="mt-3 text-sm leading-7 text-ink/62">{{ tender.excerpt }}</p>
                <RouterLink class="text-link mt-5" to="/contact#e8ebf0ck">Request tender information <PhArrowRight :size="16" weight="bold" /></RouterLink>
              </div>
            </div>
          </article>
        </div>

      </div>
    </section>
  </div>
</template>
