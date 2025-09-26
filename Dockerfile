FROM node:24-alpine
RUN mkdir -p app/ && groupadd appgroup && useradd appuser && chown -R appuser:appgroup app/
USER appuser
WORKDIR app/
COPY ./app/* .
RUN npm install
EXPOSE 3000
CMD ["node", "server.js"]