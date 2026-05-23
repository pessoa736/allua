---@diagnostic disable: trailing-space, redefined-local


local args = { ... }

package.path = "./?.lua;./?/init.lua;" .. package.path

local CE = require("CheckExec")
require("utils")


---@class TensorLib:tablelib
local lib = {}


---@class MetaTensor: metatable
lib.metaTensor = {}
lib.metaTensor.__index = lib.metaTensor


---@param self? TensorLib
---@return MetaTensor
lib.getMetaTensor = function(self)
  return (self or lib).metaTensor
end


---@class Tensor: table, MetaTensor
---@field order integer
---@field shape integer[]
---@field n_items integer



---@param A Tensor
---@param In integer index in array 1d
---@return number[] Indexs current in tensor
lib.metaTensor.NDCurrentIndexs = function(A, In)
  local t = {}
  local oldIs = 1

  for i = 1, A.order do
    t[i] = ((In - 1) // oldIs) % A.shape[i] + 1
    oldIs = oldIs * A.shape[i]
  end

  return t
end


---@param A Tensor
---@param inds integer[] indexs in array N dimensional
---@return integer Index current in 1d
lib.metaTensor.CurrentIndex1D = function(A, inds)
  local idx = 1
  local oldIs = 1

  for i = 1, A.order do
    idx = idx + (inds[i] - 1) * oldIs
    oldIs = oldIs * A.shape[i]
  end

  return idx
end



---@param A Tensor
---@param fun fun(i:number, v:number):number
---@return Tensor mappedTensor
lib.metaTensor.map = function(A, fun)
  for i = 1, A.n_items do
    A[i] = fun(i, A[i])
  end
  return A
end

---@param A Tensor
---@param B Tensor
---@return boolean
lib.metaTensor.isSameOrder = function(A, B)
  return A.order == B.order
end


---@param A Tensor
---@param B Tensor
---@return boolean
lib.metaTensor.isSameShape = function(A, B)
  if not A:isSameOrder(B) then
    return false
  end
  for i = 1, A.order do
    if A.shape[i] ~= B.shape[i] then return false end
  end

  return true
end


---@param A Tensor
---@param B Tensor
---@return Tensor sum
lib.metaTensor.__add = function(A, B)
  if not A:isSameShape(B) then
    error("invalid sum: tensor not are same shape")
  end

  local C = lib:createTensor(A.shape, function(i)
    return A[i] + B[i]
  end)

  return C
end


---@param A Tensor
---@return Tensor unm
lib.metaTensor.__unm = function(A)
  local B = lib:createTensor(A.shape, function(i)
    return -A[i]
  end)

  return B
end


---@param A Tensor
---@param B Tensor
---@return Tensor sub
lib.metaTensor.__sub = function(A, B)
  if not A:isSameShape(B) then
    error("invalid sum: tensor not are same shape")
  end

  return A + (-B)
end


---multiply element by elemente
---@param A Tensor
---@param B Tensor
---@return Tensor Mult
lib.metaTensor.__mul = function(A, B)
  return A:map(function(i, v)
    return v * B[i]
  end)
end



---@param A Tensor
---@param B Tensor
---@param axle_A integer
---@param axle_B integer
---@return Tensor contraction
lib.metaTensor.contraction = function(A, B, axle_A, axle_B)
  local ASh, BSh = table.copy(A.shape, B.shape)

  if A.shape[axle_A] ~= B.shape[axle_B] then
    error("invalid contraction: dimensions not are equal")
  end

  table.remove(ASh, axle_A)
  table.remove(BSh, axle_B)

  local shape = {}
  for _, v in ipairs(ASh) do table.insert(shape, v) end
  for _, v in ipairs(BSh) do table.insert(shape, v) end


  local t = lib:createTensor(shape, function(i, self)
    local indexs = self:NDCurrentIndexs(i)
    local InA, InB = table.cut(indexs, #ASh)

    local sum = 0

    for k = 1, A.shape[axle_A] do
      table.insert(InA, axle_A, k)
      table.insert(InB, axle_B, k)

      local idx_A = A:CurrentIndex1D(InA)
      local idx_B = B:CurrentIndex1D(InB)

      sum = sum + (A[idx_A] * B[idx_B])

      table.remove(InA, axle_A)
      table.remove(InB, axle_B)
    end
    return sum
  end)

  return t
end

---@param A Tensor
---@param B Tensor
---@return Tensor ProductExtern
lib.metaTensor.Extern = function(A, B)
  local ASh, BSh = table.copy(A.shape, B.shape)

  local shape = {}
  for _, v in ipairs(ASh) do table.insert(shape, v) end
  for _, v in ipairs(BSh) do table.insert(shape, v) end


  local t = lib:createTensor(shape, function(i, self)
    local indexs = self:NDCurrentIndexs(i)
    local InA, InB = table.cut(indexs, #ASh)

    local idx_A = A:CurrentIndex1D(InA)
    local idx_B = B:CurrentIndex1D(InB)

    return (A[idx_A] * B[idx_B])
  end)

  return t
end

---@param A Tensor
---@return number
lib.metaTensor.generalSum = function(A)
  local sum = 0

  A:map(function(_, v)
    sum = sum + v
    print(sum, _, v)

    return v
  end)

  return sum
end

---@param shape integer[]
---@param dv number | fun(i: number, self: Tensor):number
---@return Tensor
function lib:createTensor(shape, dv)
  local T = {}
  if type(shape) == "table" then
    T.order = #shape
    T.shape = shape
  elseif type(shape) == "number" then
    T.order = 0
    T.shape = { shape }
  end
  T.n_items = 1

  if not T.order then error("expected 1# argument") end
  if not T.shape then error("expected 2# argument") end

  for i = 0, T.order do
    T.n_items = T.n_items * (T.shape[i] or 1)
  end

  setmetatable(T, self.metaTensor)

  for i = 1, T.n_items do
    T[i] = (type(dv) == "function" and dv(i, T) or dv) or 0
  end

  return T
end

---check if i==j==k==l ...
---@param shape integer[]
---@return boolean
lib.checkIndexIsDiagonal = function(shape)
  for i = 1, #shape do
    if shape[1] ~= shape[i] then
      return false
    end
  end

  return true
end



---@param A Tensor
---@param dim1 integer
---@param dim2 integer
---@return Tensor transposed
lib.metaTensor.transpose = function(A, dim1, dim2)

end

---@param L TensorLib
---@param n integer matrix square shape
---@return Tensor matrix eye
lib.eye = function(L, n, order)
  local order = order or 2             -- if not define then the order is equal 2
  local shape = table.Repeat(n, order) -- Ex: NxN, NxNxN, NxNxNxN

  return L:createTensor(shape, function(i, self)
    local _idx = self:NDCurrentIndexs(i)

    local is_diagonal = L.checkIndexIsDiagonal(_idx)

    return (is_diagonal and 1 or 0)
  end)
end

---@param tensor Tensor
function lib:PrintAllItems(tensor)
  local str = ""
  for i = 1, tensor.n_items do
    str = str .. tensor[i] .. " "
  end
  print(str)
end

if CE(args, "test:tensor") then
  local t1 = lib:createTensor({ 2, 3 }, function(i)
    return i + math.random(0, 2)
  end)

  local t2 = lib:createTensor({ 2, 3, 2 }, function(i)
    return i - math.random(0, 2)
  end)

  print("tensor 1° T2x3: ")
  lib:PrintAllItems(t1)
  print("tensor 2° T2x3x2: ")
  lib:PrintAllItems(t2)

  print("\nncontraction T in D1: ")
  lib:PrintAllItems(t1:contraction(t2, 1, 1))
  print("contraction T in D2: ")
  lib:PrintAllItems(t1:contraction(t2, 2, 2))
  print("contraction T in D1 e D3: ")
  lib:PrintAllItems(t1:contraction(t2, 1, 3))

  print("\nmult:")
  lib:PrintAllItems(lib:createTensor({ 1 }, 2))

  print("\neye:")
  lib:PrintAllItems(lib:eye(3, 3))

  print("\n general sum: ")
  print(lib:eye(3):generalSum())
end

return lib
