import "@nomicfoundation/hardhat-ethers";
import { HardhatUserConfig } from "hardhat/config";
import * as dotenv from "dotenv";

dotenv.config();

const accounts: string[] = JSON.parse(process.env.EVM_PRIVATE_KEYS || "[]").map(
  (key: string) => key.startsWith("0x") ? key : "0x" + key
);

const config: HardhatUserConfig = {
  solidity: "0.8.10",
  networks: {
    mainnet: {
      type: "http", // ✅ required in Hardhat v3
      url: process.env.MAINNET_RPC_URL || "",
      accounts: accounts.length > 0 ? accounts : [process.env.PRIVATE_KEY!],
      chainId: 1,
    },
  },
};

export default config;