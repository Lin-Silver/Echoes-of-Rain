FROM node:22-bookworm-slim
WORKDIR /app
COPY gateway/ ./gateway/
COPY index.* ./web/
COPY notices/ ./web/notices/
EXPOSE 7860
CMD ["node", "gateway/modelscope/server.mjs"]
