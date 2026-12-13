FROM node:22-slim AS build
WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci
COPY . .

ARG VITE_GOOGLE_CLIENT_ID=
ENV VITE_API_URL=/api
ENV VITE_GOOGLE_CLIENT_ID=${VITE_GOOGLE_CLIENT_ID}
RUN npm run build

WORKDIR /app/server
COPY server/package.json server/package-lock.json ./
RUN npm ci
COPY server/prisma ./prisma
COPY server/src ./src
ENV DATABASE_URL=postgresql://build:build@localhost:5432/build?schema=public
ENV DIRECT_URL=postgresql://build:build@localhost:5432/build?schema=public
RUN npm run db:generate:production

FROM node:22-slim AS runtime
WORKDIR /app/server
ENV NODE_ENV=production

COPY --from=build /app/server/package.json ./package.json
COPY --from=build /app/server/node_modules ./node_modules
COPY --from=build /app/server/prisma ./prisma
COPY --from=build /app/server/src ./src
COPY --from=build /app/server/generated ./generated
COPY --from=build /app/dist /app/dist

EXPOSE 8080
CMD ["sh", "-c", "npx prisma migrate deploy --schema prisma/schema.postgresql.prisma && node src/index.js"]
