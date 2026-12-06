import asyncio

from dotenv import load_dotenv

from agent.customer_service_agent import run


async def main():
    print("Hello from agentic-postgrest-query!")
    await run()


if __name__ == "__main__":
    load_dotenv()
    asyncio.run(main())
