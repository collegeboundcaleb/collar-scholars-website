import { createApp } from 'vue'
import App from './App.vue'
import router from './router'

// Vuetify Styles & Icons (These MUST be imported)
import 'vuetify/styles'
import '@mdi/font/css/materialdesignicons.css'
import './assets/app.css'
import { createVuetify } from 'vuetify'
import * as components from 'vuetify/components'
import * as directives from 'vuetify/directives'

const vuetify = createVuetify({
  components,
  directives,
  theme: {
    defaultTheme: 'light',
  },
})

const app = createApp(App)

app.use(router)
app.use(vuetify) // This tells Vue to use Vuetify

app.mount('#app')