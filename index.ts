const {PGlite} = require('@electric-sql/pglite');
const {PGLiteSocketServer} = require('@electric-sql/pglite-socket');
const {z} = require('zod');

const AppConfig = z.object({
  NODE_ENV: z.enum(['development', 'production', 'test']).default('production'),
  DEBUG: z.int().min(0).max(5).default(
    process.env.NODE_ENV === 'production' ? 0 : 5
  ),
});

const appConfig = AppConfig.parse(process.env);

const main = async () => {

  // Create a PGlite instance
  const db = await PGlite.create(
    "/app/data",
    {
      dataDir: '/app/data',
      debug: 5,
    }
  )

  // Create and start a socket server
  const server = new PGLiteSocketServer({
    db,
    port: 5432,
    host: '0.0.0.0',
    inspect: appConfig.NODE_ENV === 'production',
    debug: appConfig.NODE_ENV === 'production',
    connectionQueueTimeout: Number.MAX_SAFE_INTEGER,
  })

  await server.start()

  process.on('SIGINT', async () => {
    await server.stop()
    await db.close()
    console.log('Server stopped and database closed')
    process.exit(0)
  })
}

main()
  .then(() => {
    console.log('Server started on 0.0.0.0:5432')
  })
  .catch(console.error)

module.exports = main;
