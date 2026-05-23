return function(arg, term)
  if type(arg) == "table" then
    for k, v in ipairs(arg) do
      if v:match(term) then return true end
    end
  end
  return false
end
