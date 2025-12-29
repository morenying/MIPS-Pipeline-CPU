// MIPS 5级流水线CPU数据通路可视化
// 学号: 2023212167 | 姓名: 莫仁鹰

import { createApp } from 'vue'
import { createPinia } from 'pinia'
import './styles/global.css'
import App from './App.vue'

const app = createApp(App)
const pinia = createPinia()

app.use(pinia)
app.mount('#app')
