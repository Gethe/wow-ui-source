FuzzySearch = {};

-- Ranks whole strings against each other. Lower is better.
function FuzzySearch.ScoreStrings(searchText, otherString)
	local subStringStartIndex, subStringEndIndex = otherString:find(searchText, 1, true);
	local hasSubString = not not subStringStartIndex;

	local editDistance = CalculateStringEditDistance(searchText, otherString);
	if not hasSubString and editDistance == math.max(#searchText, #otherString) then
		return 100; -- not even close
	end
	
	local subStringScore = hasSubString and -#searchText * 10 or 0;
	local startOfMatchScore = hasSubString and ClampedPercentageBetween(subStringStartIndex, 15, 1) * -2 * #searchText or 0;

	return editDistance + subStringScore + startOfMatchScore;
end

-- Unlike ScoreStrings, the matcher below answers whether a longer text contains the search text
-- with a few typos, without ranking.

-- Search text shorter than the first length must match exactly. Longer text allows more typos.
local FuzzyMinLengthForOneEdit = 4;
local FuzzyMinLengthForTwoEdits = 8;

local function GetMaxEdits(length)
	if length >= FuzzyMinLengthForTwoEdits then
		return 2;
	elseif length >= FuzzyMinLengthForOneEdit then
		return 1;
	end
	return 0;
end

-- Any match within N edits contains at least one piece of the search text, when it is split into N + 1
-- pieces, unchanged. That lets plain finds reject most texts before the slower edit distance runs.
local function SplitIntoPieces(text, count)
	local pieces = {};
	local length = #text;
	for index = 1, count do
		local first = math.floor((index - 1) * length / count) + 1;
		local last = math.floor(index * length / count);
		table.insert(pieces, text:sub(first, last));
	end
	return pieces;
end

-- The caller is responsible for casing. Create the matcher once and reuse it for every text.
function FuzzySearch.CreateMatcher(searchText)
	local matcher = {text = searchText, maxEdits = GetMaxEdits(#searchText)};
	if matcher.maxEdits > 0 then
		matcher.pieces = SplitIntoPieces(searchText, matcher.maxEdits + 1);
		-- Not unpacked with a single byte() call, which fails for long search text.
		matcher.bytes = {};
		for index = 1, #searchText do
			matcher.bytes[index] = searchText:byte(index);
		end
	end
	return matcher;
end

-- True when some part of the text is within the matcher's allowed edits of its search text.
function FuzzySearch.Contains(text, matcher)
	if text:find(matcher.text, 1, true) then
		return true;
	end

	if matcher.maxEdits == 0 then
		return false;
	end

	-- A match is at least as long as the search text minus the edits that may remove characters from it.
	if #text + matcher.maxEdits < #matcher.text then
		return false;
	end

	local pieceFound = false;
	for index, piece in ipairs(matcher.pieces) do
		if text:find(piece, 1, true) then
			pieceFound = true;
			break;
		end
	end

	if not pieceFound then
		return false;
	end

	local bytes = matcher.bytes;
	local length = #bytes;
	local maxEdits = matcher.maxEdits;

	-- distances[i] is the fewest edits between the first i characters of the search text and the
	-- text that ends at the current position. The text may begin anywhere, so the first row is 0.
	local distances = {};
	for i = 0, length do
		distances[i] = i;
	end

	for position = 1, #text do
		local byte = text:byte(position);
		local diagonal = 0;
		for i = 1, length do
			local above = distances[i];
			local best = diagonal + (bytes[i] == byte and 0 or 1);
			if above + 1 < best then
				best = above + 1;
			end
			if distances[i - 1] + 1 < best then
				best = distances[i - 1] + 1;
			end
			distances[i] = best;
			diagonal = above;
		end

		if distances[length] <= maxEdits then
			return true;
		end
	end

	return false;
end

-- Inserts the value into a list that is sorted by ascending score.
function FuzzySearch.BinaryInsert(t, value)
	local startIndex = 1;
	local endIndex = #t;
	local midIndex = 1;
	local preInsert = true;

	while startIndex <= endIndex do
		midIndex = math.floor((startIndex + endIndex) / 2);

		if value.score < t[midIndex].score then
			endIndex = midIndex - 1;
			preInsert = true;
		else
			startIndex = midIndex + 1;
			preInsert = false;
		end
	end

	table.insert(t, midIndex + (preInsert and 0 or 1), value);
end