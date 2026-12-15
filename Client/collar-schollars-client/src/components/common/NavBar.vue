<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'
import { authProfile, authUser, signOut } from '@/lib/auth'
// 1. Import the logo explicitly
import logoImg from '../../assets/images/logo.png'

const drawer = ref(false)
const router = useRouter()
const navError = ref('')
const publicLinks = [
  { title: 'About Us', to: '/' },
  { title: 'Get Involved', to: '/involved' },
  { title: 'Events', to: '/events' },
  { title: 'Raisers', to: '/raisers' },
  { title: 'Support', to: '/support' },
]
const links = computed(() => [
  ...publicLinks,
  ...(authUser.value ? [{ title: 'Portal', to: '/portal' }] : []),
])

const logoSize = '52px'

async function handleSignOut() {
  navError.value = ''
  try {
    await signOut()
    drawer.value = false
    await router.push('/')
  } catch (error) {
    navError.value = error instanceof Error ? error.message : 'Could not sign out.'
  }
}
</script>

<template>
  <v-app-bar class="site-nav" color="white" elevation="0" height="72">
    <div class="nav-content">
      <router-link to="/" class="brand-link" aria-label="Collar Scholars home">
        <v-img
          :src="logoImg"
          :style="{ width: logoSize, height: logoSize }"
          class="brand-logo"
          contain
        ></v-img>
        <span class="brand-name">Collar Scholars</span>
      </router-link>

      <v-spacer></v-spacer>

      <nav class="desktop-links d-none d-lg-flex" aria-label="Main navigation">
        <v-btn
          v-for="link in links"
          :key="link.title"
          :to="link.to"
          variant="text"
          class="nav-link text-none"
          :class="{
            'support-link': link.title === 'Support',
            'portal-link': link.title === 'Portal',
          }"
        >
          {{ link.title }}
        </v-btn>
        <v-btn v-if="!authUser" to="/login" class="nav-link text-none" variant="text">
          Sign in
        </v-btn>
        <template v-else>
          <span class="account-name">{{ authProfile?.display_name || authUser.email }}</span>
          <v-btn class="sign-out-link text-none" variant="text" @click="handleSignOut">
            Sign out
          </v-btn>
        </template>
      </nav>

      <v-app-bar-nav-icon
        class="d-flex d-lg-none"
        :aria-label="drawer ? 'Close navigation menu' : 'Open navigation menu'"
        :aria-expanded="drawer"
        @click="drawer = !drawer"
      ></v-app-bar-nav-icon>
    </div>
  </v-app-bar>

  <v-navigation-drawer
    v-model="drawer"
    location="right"
    temporary
    color="white"
    theme="light"
    class="mobile-drawer"
  >
    <div class="drawer-heading">Explore Collar Scholars</div>
    <v-alert v-if="navError" type="error" variant="tonal" class="mx-4">{{ navError }}</v-alert>
    <v-list nav>
      <v-list-item
        v-for="link in links"
        :key="link.title"
        :to="link.to"
        :title="link.title"
        @click="drawer = false"
      ></v-list-item>
      <v-list-item
        v-if="!authUser"
        to="/login"
        title="Sign in"
        @click="drawer = false"
      ></v-list-item>
      <v-list-item
        v-else
        :title="`Sign out (${authProfile?.display_name || authUser.email})`"
        @click="handleSignOut"
      ></v-list-item>
    </v-list>
  </v-navigation-drawer>
</template>

<style scoped>
.site-nav {
  position: sticky;
  top: 0;
  z-index: 20;
  border-bottom: 1px solid var(--color-border);
  backdrop-filter: blur(14px);
  background: rgba(255, 255, 255, 0.94) !important;
}

.nav-content {
  display: flex;
  width: 100%;
  align-items: center;
  padding: 0 clamp(16px, 3vw, 40px);
}

.brand-link {
  display: inline-flex;
  align-items: center;
  gap: 12px;
  color: var(--color-heading);
  text-decoration: none;
}

.brand-logo {
  flex: 0 0 auto;
}

.brand-name {
  font-size: 1rem;
  font-weight: 750;
  letter-spacing: -0.025em;
}

.desktop-links {
  align-items: center;
  gap: 2px;
}

.nav-link {
  min-height: 42px;
  padding: 0 12px !important;
  border-radius: 999px;
  color: var(--color-heading);
  font-weight: 600;
  white-space: nowrap;
}

.nav-link:hover,
.nav-link.v-btn--active:not(.support-link) {
  color: var(--color-accent);
  background: var(--color-background-mute);
}

.support-link {
  margin-left: 4px;
  margin-right: 14px;
  padding: 0 16px !important;
  color: var(--color-heading);
  background: var(--color-cta);
}

.portal-link {
  margin-right: 16px;
}

.support-link:hover {
  background: var(--color-cta-hover);
}

.account-name {
  max-width: 150px;
  overflow: hidden;
  color: var(--color-muted);
  font-size: 0.83rem;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.sign-out-link {
  color: var(--color-accent);
  font-weight: 650;
}

.drawer-heading {
  padding: 28px 20px 10px;
  color: var(--color-heading);
  font-size: 1.1rem;
  font-weight: 750;
}

@media (max-width: 420px) {
  .brand-name {
    font-size: 0.98rem;
  }

  .brand-link {
    gap: 8px;
  }
}
</style>
