# 修改 pragma 版本
find src -name "*.sol" -type f -exec sed -i '' 's/pragma solidity =0\.[56]\.[0-9]*;/pragma solidity ^0.8.20;/g' {} +
find src -name "*.sol" -type f -exec sed -i '' 's/pragma solidity >=0\.[56]\.[0-9]* <0\.[78]\.[0-9]*;/pragma solidity ^0.8.20;/g' {} +

# 删除 SafeMath import
find src -name "*.sol" -type f -exec sed -i '' '/import.*SafeMath/d' {} +

# 删除 using SafeMath
find src -name "*.sol" -type f -exec sed -i '' '/using SafeMath for uint/d' {} +

echo "Solidity version upgraded to 0.8.20"
echo "SafeMath imports removed"
echo "Please manually replace .add/.sub/.mul/.div with +/-/*/÷"