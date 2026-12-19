# Stage 1: sirf dependencies taiyaar karo
FROM node:26-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Stage 2: asal image, ismein npm nahi aayega
FROM node:26-alpine
RUN apk update && apk upgrade --no-cache
ENV NODE_ENV=production
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY app.js ./
USER node
EXPOSE 3000
CMD ["node", "app.js"]
