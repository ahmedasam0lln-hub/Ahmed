local player = game:GetService("Players").LocalPlayer
local pg = player:WaitForChild("PlayerGui")

print("=== بدء الاكتشاف ===")
print("عدد العناصر الكلي:", #pg:GetDescendants())

for _, obj in ipairs(pg:GetDescendants()) do
    if obj:IsA("TextLabel") and obj.Text ~= "" then
        -- نبني المسار الكامل للعنصر
        local path = {}
        local cur = obj
        while cur and cur ~= pg do
            table.insert(path, 1, cur.Name)
            cur = cur.Parent
        end
        local fullPath = "PlayerGui." .. table.concat(path, ".")

        print("-----")
        print("PATH :", fullPath)
        print("TEXT :", obj.Text)
        print("NAME :", obj.Name)
        print("SIZE :", tostring(obj.Size))
        print("VIS  :", obj.Visible)
    end
end

print("=== نهاية الاكتشاف ===")
