FROM node:24-alpine
RUN mkdir -p /app && groupadd -r appuser && useradd -r -g appuser appuser && chown -R appuser:appuser /app
USER appuser
WORKDIR /app
COPY ./app/* .
RUN npm install
EXPOSE 3000
CMD ["node", "server.js"]