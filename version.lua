-- Replace placeholders in raw HTML: <?quarto.version?> and <?year?>.
function RawInline(raw)
	if not raw.format:match("html") then
		return nil
	end
	if raw.text == "<?quarto.version?>" then
		return pandoc.Str(tostring(quarto.version))
	elseif raw.text == "<?year?>" then
		return pandoc.Str(os.date("%Y"))
	end
end
